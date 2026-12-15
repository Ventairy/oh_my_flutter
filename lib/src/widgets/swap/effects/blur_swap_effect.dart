part of '../swap.dart';

/// Crossfades two children while shifting focus without changing their size.
class BlurSwapEffect extends CrossfadeSwapEffect {
  /// Creates a crossfade with a maximum blur of [blur] logical pixels.
  const new({this.blur = 4, super.duration, super.curve})
    : assert(blur >= 0 && blur < double.infinity, 'blur must be finite and non-negative.');

  /// Blur sigma at the transparent end of each fade. Zero gives the same fade as [CrossfadeSwapEffect].
  final double blur;

  @override
  void _apply(double opacity, EffectTransform transform) {
    super._apply(opacity, transform);
    transform.blur(blur * (1 - opacity));
  }
}
