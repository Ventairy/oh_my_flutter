part of '../../motion.dart';

/// Owns the shared effect lifecycle without choosing a rendering strategy.
class _MotionAnimationHost extends StatefulWidget {
  const new({
    required this.controller,
    required this.effects,
    required this.startup,
    required this.interactive,
    required this.transitionBuilder,
    this.preparePlayback,
  });

  final Future<void> Function()? preparePlayback;

  final MotionController? controller;

  final List<MotionEffect> effects;

  final MotionStartup startup;

  final bool interactive;

  final Widget Function(List<_MotionApplication> applications) transitionBuilder;

  @override
  State<_MotionAnimationHost> createState() => _MotionAnimationHostState();
}

class _MotionAnimationHostState extends State<_MotionAnimationHost> {
  final _group = _MotionAnimationGroup();
  List<_MotionTrack> get _tracks => _group.tracks;
  late final MotionStartup _startup;
  bool? _reduced;
  bool _playbackRequested = false;
  int _preparation = 0;

  @override
  void initState() {
    super.initState();
    _startup = widget.startup;
    assert(_MotionDebugValidator.validateEffects(widget.effects), 'Invalid MotionEffect configuration.');
    for (final effect in widget.effects) {
      _tracks.add(_MotionTrack(effect, _group, _onComplete));
    }
    widget.controller?._attach(_play);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mode = TickerMode.valuesOf(context);
    final wasMuted = _group.muted;
    _group
      ..muted = !mode.enabled
      ..forceFrames = mode.forceFrames;
    if (wasMuted && mode.enabled) {
      for (final track in _tracks) {
        track.sendPendingStart();
      }
    }

    final reduced =
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false) || (MediaQuery.maybeReduceMotionOf(context) ?? false);
    if (reduced == _reduced) return;
    final firstBuild = _reduced == null;
    _reduced = reduced;
    if (firstBuild && !_playbackRequested && _startup == MotionStartup.play) {
      _play();
      return;
    }
    _tracks.forEach(_applyPlaybackPolicy);
  }

  void _applyPlaybackPolicy(_MotionTrack track) {
    if (!_playbackRequested) {
      track.hold(_startup == MotionStartup.skip ? 1 : 0);
    } else if (_reduced == true) {
      track.reduceMotion();
    } else {
      track.resume();
    }
  }

  @override
  void didUpdateWidget(_MotionAnimationHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach(_play);
      widget.controller?._attach(_play);
    }
    final effects = widget.effects;
    assert(_MotionDebugValidator.validateEffects(effects), 'Invalid MotionEffect configuration.');
    while (_tracks.length > effects.length) {
      _tracks.removeLast().dispose();
    }
    for (var index = 0; index < effects.length; index++) {
      final next = effects[index];
      if (index == _tracks.length) {
        final track = _MotionTrack(next, _group, _onComplete);
        _tracks.add(track);
        _applyPlaybackPolicy(track);
      } else {
        final track = _tracks[index];
        final needsRestart = track.update(next);
        if (needsRestart) _applyPlaybackPolicy(track);
      }
    }
  }

  void _play() {
    final preparation = ++_preparation;
    _playbackRequested = true;
    if (_reduced != true && widget.preparePlayback == null) {
      _scheduleAll();
      return;
    }
    for (final track in _tracks) {
      track.reset();
    }
    if (_reduced == true) {
      _reduceAll();
    } else {
      unawaited(_preparePlayback(preparation));
    }
  }

  Future<void> _preparePlayback(int preparation) async {
    final binding = WidgetsBinding.instance;
    // Let synchronous play requests coalesce and any pending source edits paint.
    if (binding.schedulerPhase == .idle && !binding.hasScheduledFrame) {
      await Future<void>.value();
    }
    if (!mounted || preparation != _preparation) return;
    if (binding.schedulerPhase != .idle || binding.hasScheduledFrame) {
      await binding.endOfFrame;
      if (!mounted || preparation != _preparation) return;
    }
    await widget.preparePlayback!();
    if (!mounted || preparation != _preparation) return;
    if (_reduced == true) {
      _reduceAll();
    } else {
      _scheduleAll();
    }
  }

  void _reduceAll() {
    for (final track in _tracks) {
      track.reduceMotion();
    }
  }

  void _scheduleAll() {
    for (final track in _tracks) {
      track.schedule();
    }
    setState(() {});
  }

  void _onComplete() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final transition = widget.transitionBuilder([
      for (final track in _tracks) track.application,
    ]);
    if (widget.interactive) return transition;
    return IgnorePointer(
      ignoring: _playbackRequested && _tracks.any((track) => !track.completed),
      child: transition,
    );
  }

  @override
  void dispose() {
    widget.controller?._detach(_play);
    _group.dispose();
    super.dispose();
  }
}
