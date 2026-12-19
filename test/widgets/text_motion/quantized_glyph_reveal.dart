part of '../text_motion_test.dart';

class _QuantizedGlyphReveal extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..fade(progress == 0 ? .001 : 1)
      ..blur(progress == 0 ? 4 : 0);
  }
}
