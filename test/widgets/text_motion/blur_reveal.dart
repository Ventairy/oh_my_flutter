part of '../text_motion_test.dart';

class _BlurReveal extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..fade(progress)
      ..blur(4 * (1 - progress));
  }
}
