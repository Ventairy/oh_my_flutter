part of '../motion_blur_retention_test.dart';

class _BlurAndFade extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..blur(4)
      ..fade(0.5);
  }
}
