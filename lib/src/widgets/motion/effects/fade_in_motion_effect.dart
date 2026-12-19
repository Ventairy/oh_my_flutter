part of '../motion.dart';

final class _FadeInMotionEffect extends MotionEffectDelegate implements MotionEffect {
  const new({
    super.delay,
    super.duration,
    super.curve,
    super.playback,
    super.onStart,
    super.onEnd,
  });

  @override
  void apply(double progress, EffectTransform transform) {
    transform.fade(progress);
  }
}
