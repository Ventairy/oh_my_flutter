part of '../../motion.dart';

class _ContinuousMotionHost extends StatefulWidget {
  const new({required this.effect, required this.activation, required this.child});

  final ContinuousMotionEffect effect;
  final ContinuousMotionActivation activation;
  final Widget child;

  @override
  State<_ContinuousMotionHost> createState() => _ContinuousMotionHostState();
}

class _ContinuousMotionHostState extends State<_ContinuousMotionHost> {
  late _ContinuousMotionTimeline _timeline = _ContinuousMotionTimeline(widget.effect);
  bool? _reduced;

  void _syncActivation() {
    if (_reduced == true) {
      _timeline.command(.reset);
      return;
    }
    _timeline.command(widget.activation._isActive ? .start : .stop);
  }

  void _onCommand() {
    if (_reduced == true) return;
    _timeline.command(widget.activation._controller!._command);
  }

  @override
  void initState() {
    super.initState();
    widget.activation._controller?.addListener(_onCommand);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mode = TickerMode.valuesOf(context);
    _timeline
      ..muted = !mode.enabled
      ..forceFrames = mode.forceFrames;
    final reduced =
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false) || (MediaQuery.maybeReduceMotionOf(context) ?? false);
    if (reduced == _reduced) return;
    _reduced = reduced;
    _syncActivation();
  }

  @override
  void didUpdateWidget(_ContinuousMotionHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.activation;
    final next = widget.activation;
    final controllerChanged = previous._controller != next._controller;
    if (controllerChanged) {
      previous._controller?.removeListener(_onCommand);
      next._controller?.addListener(_onCommand);
    }

    if (oldWidget.effect.runtimeType != widget.effect.runtimeType) {
      final previousTimeline = _timeline;
      _timeline = _ContinuousMotionTimeline(widget.effect)
        ..muted = previousTimeline.muted
        ..forceFrames = previousTimeline.forceFrames;
      previousTimeline.dispose();
      _syncActivation();
      return;
    }

    _timeline.updateEffect(widget.effect);
    if (controllerChanged || previous._active != next._active) _syncActivation();
  }

  @override
  void dispose() {
    widget.activation._controller?.removeListener(_onCommand);
    _timeline.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _MotionTransition.continuous(
    continuous: (timeline: _timeline, effect: widget.effect),
    child: widget.child,
  );
}
