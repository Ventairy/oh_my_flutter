part of 'disintegrate_small_managed_gaussian_test.dart';

class _SmallBlurPulse extends MotionEffectDelegate {
  const new(this.sigma);

  final double sigma;

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..disintegrate(progress: 0.25, direction: const Offset(1, -0.6))
      ..blur(sigma);
  }
}
