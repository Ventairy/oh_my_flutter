part of '../effect_bounds_test.dart';

class _AliasedMotionEffect extends MotionEffectDelegate {
  const new();

  @override
  EffectBounds get bounds => const EffectBounds(
    minimumOffset: Offset(-20, 0),
    maximumOffset: Offset(20, 0),
  );

  @override
  void apply(double progress, EffectTransform transform) {
    transform.translate(
      x: math.sin(progress * math.pi * 64) * 20,
      y: 0,
    );
  }
}
