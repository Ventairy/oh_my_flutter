import 'dart:async';

import 'package:flutter/foundation.dart' show SynchronousFuture, kIsWeb, listEquals;
import 'package:flutter/semantics.dart' show SemanticsBinding;
import 'package:flutter/widgets.dart';

part '_ranked_image.dart';
part '_web_image_provider.dart';

/// Shows the highest-ranked available image as soon as it has a frame.
///
/// Only the first provider starts a load. Later entries can supply previews
/// from memory or from requests already in progress. Each upgrade replaces
/// the previous frame immediately, without a transition.
///
/// See the [ProgressiveImage guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/progressive_image.md).
class ProgressiveImage extends StatefulWidget {
  /// Creates an image with a nonempty list of providers in priority order.
  const new({
    required this.ranking,
    this.width,
    this.height,
    this.fit,
    this.alignment = Alignment.center,
    this.filterQuality = FilterQuality.medium,
    this.onLoaded,
    this.onError,
    super.key,
  });

  /// Versions of one image, most preferred first.
  ///
  /// Use a new list when changing the ranking. Include a previous image here
  /// only if it is still an acceptable preview. Dimensions do not affect rank.
  final List<ImageProvider<Object>> ranking;

  /// The display width shared by all versions.
  final double? width;

  /// The display height shared by all versions.
  final double? height;

  /// How each image fits its bounds.
  final BoxFit? fit;

  /// Where to place the image within its bounds.
  final AlignmentGeometry alignment;

  /// Sampling quality when scaling an image.
  final FilterQuality filterQuality;

  /// Called once when the first provider delivers its first frame.
  final VoidCallback? onLoaded;

  /// Called when the first provider fails. A visible preview stays in place.
  ///
  /// Call `retry` once to try the failed request again. Repeated calls, calls
  /// after disposal and calls for an earlier image are ignored. Failed
  /// previews are skipped. Without a handler Flutter reports the primary error.
  final void Function(Object error, StackTrace? stackTrace, VoidCallback retry)? onError;

  @override
  State<ProgressiveImage> createState() => _ProgressiveImageState();
}

class _ProgressiveImageState extends State<ProgressiveImage> {
  DisposableBuildContext<_ProgressiveImageState>? _scrollContext;
  ImageConfiguration? _configuration;
  _RankedImage? _primary;
  List<_RankedImage?> _previews = const [];
  ImageInfo? _frame;
  int? _rank;
  bool _failed = false;
  bool _loaded = false;
  bool _paused = false;

  _RankedImage? get _visible => switch (_rank) {
    null => null,
    0 => _primary,
    final rank => _previews[rank - 1],
  };

  bool _previewsChanged(List<ImageProvider<Object>> previous) {
    final rank = _rank;
    if (rank == 0 || identical(previous, widget.ranking)) return false;
    if (rank == null) return !listEquals(previous, widget.ranking);
    if (widget.ranking.length <= rank) return true;
    // Changes below the visible image cannot improve it.
    for (var index = 1; index <= rank; index++) {
      if (previous[index] != widget.ranking[index]) return true;
    }
    return false;
  }

  void _resolve({bool primaryChanged = false, bool previewsChanged = false}) {
    assert(widget.ranking.isNotEmpty, 'Provide at least one image in ranking.');
    final configuration = createLocalImageConfiguration(
      context,
      size: widget.width != null && widget.height != null ? Size(widget.width!, widget.height!) : null,
    );
    final resolvePrimary = primaryChanged || _configuration != configuration;
    if (!resolvePrimary && !previewsChanged) return;
    _configuration = configuration;
    if (primaryChanged) _loaded = false;

    // Attach the new ranking before releasing the old one. A previous primary
    // can still be the only live copy of a newly requested preview.
    final oldPrimary = _primary;
    final oldPreviews = _previews;
    _previews = const [];
    _rank = null;
    _replace(null);
    if (resolvePrimary) _loadPrimary();
    if (_rank == null) _loadPreviews();
    if (resolvePrimary) oldPrimary?.dispose();
    for (final preview in oldPreviews) {
      preview?.dispose();
    }
  }

  void _loadPrimary() {
    _failed = false;
    _scrollContext?.dispose();
    final scrollContext = DisposableBuildContext(this);
    _scrollContext = scrollContext;
    final provider = ScrollAwareImageProvider<Object>(context: scrollContext, imageProvider: widget.ranking.first);
    _listen(stream: provider.resolve(_configuration!), rank: 0);
  }

  void _loadPreviews() {
    if (widget.ranking.length == 1) return;
    final previews = <_RankedImage?>[];
    _previews = previews;
    for (var rank = 1; rank < widget.ranking.length && _rank == null; rank++) {
      previews.add(null);
      _lookupPreview(previews: previews, rank: rank);
    }
  }

  void _lookupPreview({required List<_RankedImage?> previews, required int rank}) {
    // A SynchronousFuture must deliver a warm preview in the current build.
    final Future<Object> lookup;
    try {
      lookup = widget.ranking[rank].obtainKey(_configuration!);
    } on Object {
      return;
    }
    unawaited(
      lookup.then<void>((key) {
        if (!mounted || previews != _previews || previews.length < rank) return;
        if (!imageCache.statusForKey(key).tracked) return;
        // Both operations are synchronous. Never delegate a miss to a decoder.
        final cached = imageCache.putIfAbsent(
          key,
          () => throw StateError('Untracked preview'),
          onError: _ignorePreviewError,
        );
        if (cached != null) _listen(stream: ImageStream()..setCompleter(cached), rank: rank);
      }, onError: _ignorePreviewError),
    );
  }

  static void _ignorePreviewError(Object error, StackTrace? stack) {}

  void _listen({required ImageStream stream, required int rank}) {
    late final _RankedImage source;
    source = _RankedImage(
      stream: stream,
      listener: ImageStreamListener(
        (frame, _) => _showFrame(source: source, rank: rank, frame: frame),
        reportErrors: false,
        onError: rank == 0
            ? (error, stack) => _handleError(source: source, error: error, stack: stack)
            : _ignorePreviewError,
      ),
    );
    if (rank == 0) {
      _primary = source;
    } else {
      _previews[rank - 1] = source;
    }
    source.listen();
  }

  void _showFrame({required _RankedImage source, required int rank, required ImageInfo frame}) {
    final active = rank == 0
        ? _primary == source && !_failed
        : rank <= _previews.length && _previews[rank - 1] == source;
    if (!mounted || !active) {
      frame.dispose();
      return;
    }
    final loaded = rank == 0 && !_loaded;
    if (loaded) _loaded = true;
    setState(() {
      _rank = rank;
      _replace(frame);
    });
    while (_previews.length > rank) {
      _previews.removeLast()?.dispose();
    }
    if (_paused) source.pause();
    if (loaded && widget.onLoaded != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _primary == source && !_failed) widget.onLoaded?.call();
      });
    }
  }

  void _replace(ImageInfo? frame) {
    final previous = _frame;
    _frame = frame;
    if (previous != null) WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
  }

  void _handleError({required _RankedImage source, required Object error, required StackTrace? stack}) {
    if (!mounted || _primary != source || _failed) return;
    _failed = true;
    if (_rank == 0) {
      setState(() {
        _rank = null;
        _replace(null);
      });
      _loadPreviews();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _primary != source) return;
      final handler = widget.onError;
      if (handler == null) {
        FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack, library: 'ProgressiveImage'));
        return;
      }
      handler(error, stack, () {
        if (!mounted || _primary != source) return;
        source.dispose();
        _loaded = false;
        _loadPrimary();
      });
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final paused = !TickerMode.valuesOf(context).enabled || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (_paused != paused) {
      _paused = paused;
      if (paused) {
        _visible?.pause();
      } else {
        _visible?.resume();
      }
    }
    _resolve();
  }

  @override
  void didUpdateWidget(ProgressiveImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final primaryChanged = oldWidget.ranking.firstOrNull != widget.ranking.firstOrNull;
    final previewsChanged = !primaryChanged && _previewsChanged(oldWidget.ranking);
    if (primaryChanged || previewsChanged || oldWidget.width != widget.width || oldWidget.height != widget.height) {
      _resolve(primaryChanged: primaryChanged, previewsChanged: previewsChanged);
    }
  }

  @override
  void dispose() {
    _primary?.dispose();
    for (final preview in _previews) {
      preview?.dispose();
    }
    _scrollContext?.dispose();
    _replace(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frame = _frame;
    if (frame == null) return SizedBox(width: widget.width, height: widget.height);
    if (kIsWeb) {
      return Image(
        image: _WebImageProvider(_visible!.stream.completer!),
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        alignment: widget.alignment,
        filterQuality: widget.filterQuality,
        errorBuilder: (_, _, _) => SizedBox(width: widget.width, height: widget.height),
      );
    }
    return Semantics(
      image: true,
      child: RawImage(
        image: frame.image,
        scale: frame.scale,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        alignment: widget.alignment,
        filterQuality: widget.filterQuality,
        debugImageLabel: frame.debugLabel,
        invertColors:
            MediaQuery.maybeInvertColorsOf(context) ?? SemanticsBinding.instance.accessibilityFeatures.invertColors,
      ),
    );
  }
}
