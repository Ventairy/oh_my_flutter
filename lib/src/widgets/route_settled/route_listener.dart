part of 'route_settled.dart';

/// Runs screen-specific actions in response to navigation and app lifecycle
/// changes without changing [child].
///
/// Without an enclosing route, the listener is treated as current and settled.
/// See the [RouteListener guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/route_listener.md).
class RouteListener extends StatefulWidget {
  /// Creates a listener for the enclosing route and app lifecycle.
  const new({
    required this.child,
    this.onEnter,
    this.onResume,
    this.onSettled,
    this.onUnsettled,
    this.onProgressChanged,
    super.key,
  }) : assert(
         onEnter != null || onResume != null || onSettled != null || onUnsettled != null || onProgressChanged != null,
         'Provide at least one route callback.',
       );

  /// The widget returned unchanged while the route is observed.
  final Widget child;

  /// Starts work when the route opens or becomes current again.
  ///
  /// Runs after the first current frame, before [onSettled], without waiting
  /// for navigation motion to finish. Rebuilds and cancelled back gestures
  /// alone do not trigger another entry.
  final VoidCallback? onEnter;

  /// Refreshes the current screen whenever the app resumes.
  ///
  /// Includes brief interruptions. Mounting while the app is already resumed
  /// does not trigger this callback. Resumes while covered are skipped.
  /// If [onEnter] also applies, both callbacks run.
  final VoidCallback? onResume;

  /// Called when the route becomes current and its navigation motion finishes.
  final VoidCallback? onSettled;

  /// Called when the route starts leaving, becomes covered, or enters a gesture.
  final VoidCallback? onUnsettled;

  /// Called with the route's primary animation progress after each changed frame.
  ///
  /// Use a threshold such as `progress >= 0.6` to start an action during entry.
  /// Values increase from zero to one during entry and decrease during exit or
  /// an interactive back gesture. This is animation timeline progress, which
  /// may differ from the route's eased visual position. Covering routes do not
  /// contribute their animation progress.
  ///
  /// Reports the initial value after mounting, then only changed values, with
  /// multiple changes in one frame coalesced to the latest value. Without a
  /// route or primary animation, reports one. Replacing this callback does not
  /// replay the value; enabling it after it was null reports the current value.
  /// No callbacks run after disposal.
  final ValueChanged<double>? onProgressChanged;

  @override
  State<RouteListener> createState() => _RouteListenerState();
}

class _RouteListenerState extends State<RouteListener> with _RouteSettlementState<RouteListener> {
  AppLifecycleListener? _lifecycle;
  final List<bool> _pendingSettlements = [];
  bool _deliveryScheduled = false;
  Animation<double>? _progressAnimation;
  bool _observingProgress = false;
  bool _progressDeliveryScheduled = false;
  double? _pendingProgress;
  double? _lastDeliveredProgress;

  void _observeResume() {
    if (widget.onResume == null) {
      _lifecycle?.dispose();
      _lifecycle = null;
      return;
    }
    _lifecycle ??= AppLifecycleListener(
      onResume: () {
        if (_route?.isCurrent ?? true) widget.onResume?.call();
      },
    );
  }

  void _observeProgress() {
    final enabled = widget.onProgressChanged != null;
    final animation = enabled ? _route?.animation : null;
    if (enabled == _observingProgress && identical(animation, _progressAnimation)) return;

    _progressAnimation?.removeListener(_handleProgressChanged);
    _progressAnimation = animation;
    _observingProgress = enabled;
    _pendingProgress = null;
    _lastDeliveredProgress = null;
    if (!enabled) return;

    _progressAnimation?.addListener(_handleProgressChanged);
    _handleProgressChanged();
  }

  void _handleProgressChanged() {
    _pendingProgress = _progressAnimation?.value ?? 1;
    if (_progressDeliveryScheduled) return;
    _progressDeliveryScheduled = true;
    unawaited(
      WidgetsBinding.instance.endOfFrame.then((_) {
        _progressDeliveryScheduled = false;
        if (!mounted || !_observingProgress) return;
        final progress = _pendingProgress;
        _pendingProgress = null;
        if (progress == null || progress == _lastDeliveredProgress) return;
        _lastDeliveredProgress = progress;
        widget.onProgressChanged?.call(progress);
      }),
    );
  }

  @override
  void didChangeDependencies() {
    final wasCurrent = _routeIsCurrent;
    super.didChangeDependencies();
    if (!wasCurrent && _routeIsCurrent && widget.onEnter != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (_route?.isCurrent ?? true)) widget.onEnter?.call();
      });
    }
    _observeResume();
    _observeProgress();
  }

  @override
  void didUpdateWidget(covariant RouteListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    _observeResume();
    _observeProgress();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _progressAnimation?.removeListener(_handleProgressChanged);
    super.dispose();
  }

  @override
  void onRouteSettlementChanged({required bool settled}) {
    _pendingSettlements.add(settled);
    if (_deliveryScheduled) return;
    _deliveryScheduled = true;
    unawaited(
      WidgetsBinding.instance.endOfFrame.then((_) {
        _deliveryScheduled = false;
        if (!mounted) return;
        final events = List<bool>.of(_pendingSettlements);
        _pendingSettlements.clear();
        for (final event in events) {
          if (!mounted) return;
          if (event) {
            widget.onSettled?.call();
          } else {
            widget.onUnsettled?.call();
          }
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
