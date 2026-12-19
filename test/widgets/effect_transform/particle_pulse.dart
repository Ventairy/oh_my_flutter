part of '../effect_transform_test.dart';

class _ParticlePulse extends MotionEffectDelegate {
  const new() : super(duration: const Duration(milliseconds: 200));

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..disintegrate(progress: progress, direction: const Offset(1, 0))
      ..blur(16 * progress * (1 - progress));
  }
}
