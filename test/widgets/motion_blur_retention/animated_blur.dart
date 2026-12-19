part of '../motion_blur_retention_test.dart';

class _AnimatedBlur extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform.blur(2 + progress * 3);
  }
}
