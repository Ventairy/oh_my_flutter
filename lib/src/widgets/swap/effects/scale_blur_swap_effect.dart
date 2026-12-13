part of '../swap.dart';

/// Crossfades two children while shrinking them together and shifting focus.
class ScaleBlurSwapEffect extends BlurSwapEffect {
  /// Creates a swap that reaches [scale] halfway through the crossfade.
  const new({this.scale = 0.9, super.blur, super.duration, super.curve})
    : assert(scale > 0 && scale <= 1, 'scale must be greater than zero and at most one.');

  /// Smallest scale, greater than zero and at most one.
  final double scale;

  @override
  void _apply(double opacity, EffectTransform transform) {
    super._apply(opacity, transform);
    transform.scale(1 - (1 - scale) * 4 * opacity * (1 - opacity));
  }
}
