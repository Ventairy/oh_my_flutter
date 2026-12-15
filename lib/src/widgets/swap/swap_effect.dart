part of 'swap.dart';

/// Defines how content enters and leaves a [Swap].
///
/// Both methods receive the same progress. Automatic swaps apply [curve].
/// [Swap.driven] supplies the external animation value directly. Start
/// outgoing content at its current appearance and finish incoming content at
/// its normal appearance. Apply any fading you want explicitly.
///
/// Implementations must be synchronous, deterministic and side-effect free.
/// Never retain the transform. Keep the number and order of disintegration
/// calls constant within each method, even when delaying part of an effect.
@immutable
abstract class SwapEffect {
  /// Configures one exchange. The duration must be positive.
  const new({this.duration = const Duration(milliseconds: 300), this.curve = Curves.linear});

  // Subclasses can introduce intermediate peaks or finish with a transform.
  bool get _isBuiltIn =>
      runtimeType == CrossfadeSwapEffect || runtimeType == BlurSwapEffect || runtimeType == ScaleBlurSwapEffect;

  /// Time for both children to complete the exchange.
  final Duration duration;

  /// Easing shared by the two children.
  final Curve curve;

  /// Extra visual range for brief incoming peaks that might otherwise clip.
  EffectBounds? get incomingBounds => null;

  /// Extra visual range for brief outgoing peaks that might otherwise clip.
  EffectBounds? get outgoingBounds => null;

  /// Applies the entrance at curved [progress].
  void applyIncoming(double progress, EffectTransform transform);

  /// Applies the exit on top of the child's appearance when replaced.
  void applyOutgoing(double progress, EffectTransform transform);
}
