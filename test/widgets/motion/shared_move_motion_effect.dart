part of '../motion_test.dart';

class _SharedMoveMotionEffect extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..fade(progress)
      ..translate(x: 20 * (1 - progress), y: 0);
  }
}
