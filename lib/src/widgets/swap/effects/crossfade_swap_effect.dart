part of '../swap.dart';

/// Fades one child out while fading another in.
class CrossfadeSwapEffect extends SwapEffect {
  /// Creates a crossfade that preserves both children's size and sharpness.
  const new({super.duration, super.curve});

  @override
  void applyIncoming(double progress, EffectTransform transform) {
    _apply(progress.clamp(0.0, 1.0), transform);
  }

  @override
  void applyOutgoing(double progress, EffectTransform transform) {
    _apply((1 - progress).clamp(0.0, 1.0), transform);
  }

  void _apply(double opacity, EffectTransform transform) {
    transform.fade(opacity);
  }
}
