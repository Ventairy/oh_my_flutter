part of '../effect_transform_test.dart';

class _BlurBeforeBreakup extends MotionEffectDelegate {
  const new({required this.holdBlur, this.blurFirst = true, this.sigma = 4})
    : super(duration: const Duration(milliseconds: 200));

  final bool holdBlur;
  final bool blurFirst;
  final double sigma;

  @override
  void apply(double progress, EffectTransform transform) {
    final frameSigma = holdBlur || progress <= 0.5 ? sigma : 0.0;
    if (blurFirst) transform.blur(frameSigma);
    transform.disintegrate(progress: (progress - 0.35) / 0.65, direction: const Offset(1, 0));
    if (!blurFirst) transform.blur(frameSigma);
  }
}
