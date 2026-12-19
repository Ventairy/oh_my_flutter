part of '../motion.dart';

final class _PopMotionEffect extends MotionEffectDelegate implements MotionEffect {
  const new({
    this.scale = 0.75,
    super.delay,
    super.duration,
    super.curve,
    super.playback,
    super.onStart,
    super.onEnd,
  }) : assert(
         scale > double.negativeInfinity && scale < double.infinity,
         'scale must be finite.',
       );

  final double scale;

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..scale(scale + (1 - scale) * progress)
      ..fade(progress);
  }
}
