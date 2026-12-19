part of 'motion.dart';

/// Defines how a widget or individual character changes over a timed animation.
///
/// Implement [apply] and pass the delegate to [MotionEffect.custom].
/// Use the same delegate for a whole widget in [Motion] or for each
/// staggered character in [TextMotion].
///
/// See the [Motion guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/motion.md#create-a-custom-timed-effect)
/// for custom effects and paint bounds.
///
/// A one-shot effect receives progress from `0` to `1` and remains at `1`
/// after completion. A looping effect repeatedly receives `0` through `1`, so
/// its visual states at both endpoints should be equivalent.
///
/// ```dart
/// class SlideInMotionEffect extends MotionEffectDelegate {
///   const SlideInMotionEffect()
///       : super(duration: Duration(milliseconds: 240));
///
///   @override
///   void apply(double progress, EffectTransform transform) {
///     transform.translate(x: 24 * (1 - progress), y: 0);
///   }
/// }
/// ```
@immutable
abstract class MotionEffectDelegate {
  /// Configures playback for the custom effect.
  const new({
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.linear,
    this.playback = MotionPlayback.once,
    this.onStart,
    this.onEnd,
  });

  /// Time to wait before this effect starts.
  ///
  /// The delay defaults to zero and must not be negative. Effects in
  /// [Motion.list] may use different delays to overlap or stagger playback.
  final Duration delay;

  /// Time taken to move from animation progress `0` to `1`.
  ///
  /// For [MotionPlayback.loop], this is the duration of one complete cycle.
  /// This must be positive.
  final Duration duration;

  /// Curve applied to the animation progress before the effect receives it.
  final Curve curve;

  /// Whether this effect runs once or loops while mounted.
  final MotionPlayback playback;

  /// Called when this effect begins playback after its [delay].
  ///
  /// The callback fires independently for every effect in [Motion.list]. It
  /// does not fire while playback is paused by [TickerMode]. A one-shot effect
  /// skipped by a reduced-motion preference fires this callback immediately
  /// before [onEnd]. Rebuilding does not replay an effect or this callback.
  final VoidCallback? onStart;

  /// Called when this effect completes one-shot playback.
  ///
  /// The callback fires independently for every effect in [Motion.list]. It
  /// is not called when playback is canceled by removal or disposal. Looping
  /// effects do not complete while mounted, so they do not call this callback.
  /// A one-shot effect skipped by a reduced-motion preference calls [onStart]
  /// and then this callback immediately.
  final VoidCallback? onEnd;

  /// Visual bounds that Motion must always keep available for this effect.
  ///
  /// Leave this null for a gradual, one-way change. To prevent clipping,
  /// declare the full extent of abrupt or oscillating movement, brief
  /// rotations and blur peaks. Include any overshoot from [curve].
  /// These bounds reserve room without limiting the effect's movement.
  EffectBounds? get bounds => null;

  /// Applies this effect at curved [progress].
  ///
  /// Implementations must be deterministic, side-effect free, synchronous,
  /// and must not retain [transform]. Keep the number and order of
  /// disintegration calls, and their particle sizes, constant across progress.
  /// Delay an operation by keeping its progress at zero rather than omitting it.
  void apply(double progress, EffectTransform transform);
}
