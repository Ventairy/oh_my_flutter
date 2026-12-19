part of '../effect_bounds_test.dart';

class _UnderdeclaredMotionEffect extends MotionEffectDelegate {
  const new();

  @override
  EffectBounds get bounds => const EffectBounds(
    minimumOffset: Offset(-2, 0),
    maximumOffset: Offset(2, 0),
  );

  @override
  void apply(double progress, EffectTransform transform) {
    transform.translate(x: progress * 20, y: 0);
  }
}
