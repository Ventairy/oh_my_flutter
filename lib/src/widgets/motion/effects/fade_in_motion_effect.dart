part of '../motion.dart';

/// Fades a child from transparent to fully opaque.
class FadeInMotionEffect extends MotionEffect {
  /// Creates a fade-in effect.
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
