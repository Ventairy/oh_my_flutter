part of '../effect_transform_test.dart';

class _DelayedBlur extends MotionEffectDelegate {
  const new() : super(delay: const Duration(milliseconds: 100), duration: const Duration(milliseconds: 100));

  @override
  void apply(double progress, EffectTransform transform) {
    transform.blur(4 * progress);
  }
}
