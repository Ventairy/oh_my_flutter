part of '../effect_bounds_test.dart';

class _AliasedBlurEffect extends MotionEffectDelegate {
  const new();

  @override
  EffectBounds get bounds => const EffectBounds(maximumBlurSigma: 4);

  @override
  void apply(double progress, EffectTransform transform) {
    if (progress > 0.1 && progress < 0.101) transform.blur(4);
  }
}
