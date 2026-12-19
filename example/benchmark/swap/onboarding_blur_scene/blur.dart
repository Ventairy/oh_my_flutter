part of '../onboarding_blur_scene.dart';

class _Blur extends MotionEffectDelegate {
  const new(this.sigma);

  final double sigma;

  @override
  void apply(double progress, EffectTransform transform) => transform.blur(sigma * (1 - progress));
}
