part of '../motion.dart';

/// Moves a child for as long as [Motion.continuous] is active.
///
/// Attack and release describe the time to travel the full weight range.
/// A partial rise or fall takes proportionally less time. Both durations
/// must be nonnegative. When both are zero, a temporary attack has no effect.
///
/// See the [Motion guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/motion.md#start-stop-and-reinforce-movement).
@immutable
sealed class ContinuousMotionEffect implements ContinuousMotionEffectDelegate {
  /// Oscillates along [offset] at [frequency] cycles per second (default 6).
  ///
  /// Rises over 50 ms and settles over 250 ms by default.
  const factory shake({
    required Offset offset,
    double frequency,
    Duration attack,
    Duration release,
  }) = _ContinuousShake;

  /// Spins clockwise at [degreesPerSecond] (default 360) at full weight.
  ///
  /// Negative speeds reverse direction. By default the child accelerates
  /// over 200 ms and slows over 300 ms, keeping its final orientation.
  const factory rotate({
    double degreesPerSecond,
    Duration attack,
    Duration release,
  }) = _ContinuousRotate;

  /// Drifts up and down by [distance] logical pixels (default 8) each way.
  ///
  /// A full cycle takes [period] (default 2400 ms). By default movement
  /// begins at full strength after [delay] and releases over 300 ms.
  const factory floating({
    double distance,
    Duration period,
    Duration delay,
    Curve curve,
    Duration attack,
    Duration release,
  }) = _ContinuousFloating;

  /// Fades to [minOpacity] (default 0.5) and back over [period] (default 2 s).
  ///
  /// By default pulsing begins at full strength after [delay] and fades
  /// back to the child's normal opacity over 200 ms when stopped.
  const factory pulseFade({
    double minOpacity,
    Duration period,
    Duration delay,
    Curve curve,
    Duration attack,
    Duration release,
  }) = _ContinuousPulseFade;

  /// Uses the timing, bounds and poses defined by [delegate].
  const factory custom(ContinuousMotionEffectDelegate delegate) = _CustomContinuousEffect;
}
