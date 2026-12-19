part of '../effect_transform_test.dart';

class _ScaleAndFadeEffect extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..scale(0.8)
      ..fade(0.6);
  }
}
