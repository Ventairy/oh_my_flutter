part of '../swap.dart';

/// Crossfades two children while shifting focus without changing their size.
class BlurSwapEffect extends SwapEffect {
  /// Creates a crossfade with a maximum blur of [blur] logical pixels.
  const new({this.blur = 4, super.duration, super.curve})
    : assert(blur >= 0 && blur < double.infinity, 'blur must be finite and non-negative.');

  /// Blur sigma at the transparent end of each fade. Use zero for a plain crossfade.
  final double blur;

  @override
  void applyIncoming(double progress, EffectTransform transform) {
    _apply(progress.clamp(0.0, 1.0), transform);
  }

  @override
  void applyOutgoing(double progress, EffectTransform transform) {
    _apply((1 - progress).clamp(0.0, 1.0), transform);
  }

  void _apply(double opacity, EffectTransform transform) {
    transform
      ..fade(opacity)
      ..blur(blur * (1 - opacity));
  }
}
