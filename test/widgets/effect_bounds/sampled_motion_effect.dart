part of '../effect_bounds_test.dart';

class _SampledMotionEffect extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform.translate(x: progress * 20, y: 0);
  }
}
