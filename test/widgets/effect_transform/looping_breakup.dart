part of '../effect_transform_test.dart';

class _LoopingBreakup extends MotionEffectDelegate {
  const new() : super(duration: const Duration(milliseconds: 100), playback: MotionPlayback.loop);

  @override
  void apply(double progress, EffectTransform transform) {
    transform.disintegrate(progress: 0.05 + 0.9 * progress, direction: const Offset(1, 0));
  }
}
