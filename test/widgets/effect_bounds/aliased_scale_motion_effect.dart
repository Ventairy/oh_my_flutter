part of '../effect_bounds_test.dart';

class _AliasedScaleMotionEffect extends MotionEffectDelegate {
  const new();

  @override
  EffectBounds get bounds => const EffectBounds(maximumScale: 2);

  @override
  void apply(double progress, EffectTransform transform) {
    transform.scale(1 + math.sin(progress * math.pi * 64));
  }
}
