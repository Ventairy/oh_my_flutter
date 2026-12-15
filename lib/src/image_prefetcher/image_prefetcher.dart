import 'dart:async';
import 'dart:collection';

import 'package:flutter/widgets.dart';

part '_image_prefetcher_entry.dart';
part 'image_prefetcher_request.dart';
part 'image_prefetcher_requests.dart';

/// Prepares images before they come into view as a list or gallery moves.
///
/// Call [update] with the images you want next and [dispose] when finished.
/// See the [ImagePrefetcher guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/image_prefetcher.md).
final class ImagePrefetcher {
  /// Creates an independent group of prefetch requests.
  new({this.onLoaded});

  /// Called once on the first successful download or decode while an image
  /// stays requested. Removing and requesting it again allows another notice.
  final ValueChanged<ImageProvider<Object>>? onLoaded;

  final _active = <(ImageProvider<Object>, ImageConfiguration), _ImagePrefetcherEntry>{};
  final _pending = Queue<_ImagePrefetcherEntry>();
  Map<ImageProvider<Object>, _ImagePrefetcherEntry> _desired = {};
  _ImagePrefetcherEntry? _priority;
  int _limit = 1;
  bool _disposed = false;

  /// Replaces the desired images, keeping relevant work and releasing images
  /// no longer requested. Pass an empty collection to clear the selection.
  ///
  /// Equal providers share the earliest position and strongest preparation.
  /// Pass the same [configuration] used for display for context-sensitive
  /// images. Changing it starts a new selection.
  ///
  /// A [priority] request blocks new ordinary work until it settles. It can
  /// use one extra slot while earlier work finishes. Already started loads
  /// are allowed to finish, even when the selection or limit changes.
  void update({
    required ImagePrefetcherRequests requests,
    ImagePrefetcherRequest? priority,
    ImageConfiguration configuration = ImageConfiguration.empty,
  }) {
    if (_disposed) return;
    _limit = requests._maxConcurrency;
    final selection = <ImageProvider<Object>, ImagePrefetcherRequest>{};
    if (priority != null) selection[priority.image] = priority;
    for (final request in requests._requests) {
      final previous = selection[request.image];
      if (previous == null || request._requiresMoreThan(previous)) selection[request.image] = request;
    }

    final next = <ImageProvider<Object>, _ImagePrefetcherEntry>{};
    for (final request in selection.values) {
      final previous = _desired[request.image];
      final entry = previous?.configuration == configuration ? previous : _active[(request.image, configuration)];
      if (entry == null) {
        next[request.image] = _ImagePrefetcherEntry(request: request, configuration: configuration);
      } else {
        next[request.image] = entry..update(request);
      }
    }
    for (final entry in _desired.values) {
      if (next[entry.request.image] != entry && !_active.containsKey(entry.key)) entry.release();
    }
    _desired = next;
    _priority = priority == null ? null : next[priority.image];
    _schedule();
  }

  /// Whether [image] has completed a download or decode in this selection.
  /// A previously loaded image may have since left the cache.
  bool hasLoaded(ImageProvider<Object> image) => _desired[image]?.loaded ?? false;

  /// Retries a failed [image] if still requested. Other images are unaffected.
  void retry(ImageProvider<Object> image) {
    final entry = _desired[image];
    if (entry == null || !entry.failed || _active.containsKey(entry.key)) return;
    entry
      ..attempted = null
      ..failed = false;
    _schedule();
  }

  /// Releases retained images and stops scheduling and reporting results.
  void dispose() {
    _disposed = true;
    _pending.clear();
    _priority = null;
    for (final entry in {..._desired.values, ..._active.values}) {
      entry.release();
    }
    _desired.clear();
    _active.clear();
  }

  void _schedule() {
    _pending.clear();
    for (final entry in _desired.values) {
      if (entry != _priority && entry.needsWork && !_active.containsKey(entry.key)) _pending.add(entry);
    }
    _drain();
  }

  void _drain() {
    final priority = _priority;
    if (priority != null) {
      if (_active.containsKey(priority.key)) return;
      if (priority.needsWork) {
        if (_active.length <= _limit) unawaited(_run(priority));
        return;
      }
    }
    // After a priority change, one obsolete operation may still occupy
    // the extra slot. Keep the new selection moving while it finishes.
    final draining = priority != null && _active.values.any((entry) => _desired[entry.request.image] != entry);
    final capacity = draining ? _limit + 1 : _limit;
    final selection = _desired;
    while (_active.length < capacity && _pending.isNotEmpty) {
      unawaited(_run(_pending.removeFirst()));
      // A download can synchronously submit a different selection.
      if (!identical(selection, _desired)) return;
    }
  }

  Future<void> _run(_ImagePrefetcherEntry entry) async {
    _active[entry.key] = entry;
    final firstLoad = !entry.loaded;
    await entry.prepare();
    _active.remove(entry.key);
    final image = entry.request.image;
    if (_desired[image] != entry) {
      entry.release();
      _drain();
      return;
    }
    try {
      if (firstLoad && entry.loaded) onLoaded?.call(image);
    } finally {
      if (entry.needsWork) {
        _schedule();
      } else {
        _drain();
      }
    }
  }
}
