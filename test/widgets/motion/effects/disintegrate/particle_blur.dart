part of 'disintegrate_particle_blur_bounds_test.dart';

class _ParticleBlur extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..disintegrate(progress: 0, direction: Offset.zero)
      ..blur(12);
  }
}
