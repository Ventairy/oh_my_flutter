part of '../motion.dart';

final class _RotateMotionEffect extends MotionEffectDelegate implements MotionEffect {
  const new({
    required this.degrees,
    super.delay,
    super.duration,
    super.curve,
    super.playback,
    super.onStart,
    super.onEnd,
  }) : assert(
         degrees > double.negativeInfinity && degrees < double.infinity,
         'degrees must be finite.',
       );

  final double degrees;

  @override
  void apply(double progress, EffectTransform transform) {
    transform.rotate(degrees * progress);
  }
}
