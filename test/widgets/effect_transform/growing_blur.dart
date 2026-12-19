part of '../effect_transform_test.dart';

class _GrowingBlur extends MotionEffectDelegate {
  const new() : super(duration: const Duration(milliseconds: 200));

  @override
  void apply(double progress, EffectTransform transform) {
    transform.blur(6 * progress);
  }
}
