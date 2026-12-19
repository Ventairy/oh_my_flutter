part of 'motion.dart';

/// Animates a widget or each character over a fixed duration.
///
/// Use with [Motion], [Motion.list], [Motion.driven] or [TextMotion].
/// Effects play once over 300 ms with a linear curve by default.
/// Choose [MotionPlayback.loop] to repeat the complete timeline.
///
/// See the [Motion guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/motion.md#apply-a-timed-effect).
@immutable
sealed class MotionEffect implements MotionEffectDelegate {
  /// Reveals the child from transparent to opaque.
  const factory fadeIn({
    Duration delay,
    Duration duration,
    Curve curve,
    MotionPlayback playback,
    VoidCallback? onStart,
    VoidCallback? onEnd,
  }) = _FadeInMotionEffect;

  /// Translates the child between two offsets in logical pixels.
  const factory move({
    required Offset begin,
    required Offset end,
    Duration delay,
    Duration duration,
    Curve curve,
    MotionPlayback playback,
    VoidCallback? onStart,
    VoidCallback? onEnd,
  }) = _MoveMotionEffect;

  /// Fades the child in while scaling from [scale] (default 0.75) to its normal size.
  const factory pop({
    double scale,
    Duration delay,
    Duration duration,
    Curve curve,
    MotionPlayback playback,
    VoidCallback? onStart,
    VoidCallback? onEnd,
  }) = _PopMotionEffect;

  /// Turns the child clockwise by [degrees]. Use negative values for counterclockwise motion.
  const factory rotate({
    required double degrees,
    Duration delay,
    Duration duration,
    Curve curve,
    MotionPlayback playback,
    VoidCallback? onStart,
    VoidCallback? onEnd,
  }) = _RotateMotionEffect;

  /// Grows the child from [scale] (default zero) to its normal size.
  const factory scaleIn({
    double scale,
    Duration delay,
    Duration duration,
    Curve curve,
    MotionPlayback playback,
    VoidCallback? onStart,
    VoidCallback? onEnd,
  }) = _ScaleInMotionEffect;

  /// Scales the child from its normal size to [scale] (default zero).
  const factory scaleOut({
    double scale,
    Duration delay,
    Duration duration,
    Curve curve,
    MotionPlayback playback,
    VoidCallback? onStart,
    VoidCallback? onEnd,
  }) = _ScaleOutMotionEffect;

  /// Shakes along [offset] for [count] alternating excursions (default three).
  ///
  /// [damping] controls linear decay from full strength. Zero preserves the
  /// amplitude and one (the default) fades it to zero by the end.
  const factory shake({
    required Offset offset,
    int count,
    double damping,
    Duration delay,
    Duration duration,
    Curve curve,
    MotionPlayback playback,
    VoidCallback? onStart,
    VoidCallback? onEnd,
  }) = _ShakeMotionEffect;

  /// Breaks the child into particles that disperse along [direction].
  const factory disintegrate({
    required Offset direction,
    Duration delay,
    Duration duration,
    Curve curve,
    MotionPlayback playback,
    VoidCallback? onStart,
    VoidCallback? onEnd,
  }) = _DisintegrateMotionEffect;

  /// Uses the timing, bounds and visual operations of [delegate].
  const factory custom(MotionEffectDelegate delegate) = _CustomTimedEffect;
}
