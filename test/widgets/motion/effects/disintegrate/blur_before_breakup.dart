part of 'disintegrate_particle_blur_bounds_test.dart';

class _BlurBeforeBreakup extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..blur(4 + 0.5 * progress)
      ..disintegrate(progress: (progress - 0.12) / 0.88, direction: const Offset(1, -0.6));
  }
}
