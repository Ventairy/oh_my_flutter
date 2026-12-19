part of '../motion/motion.dart';

/// A reusable effect whose timing is owned by an external animation.
abstract class DrivenEffect extends MotionEffectDelegate implements MotionEffect {
  /// Set [boundedByEndpoints] only when no intermediate frame can extend
  /// beyond the combined bounds of the first and last frames.
  new({
    required super.curve,
    required super.duration,
    required this.boundedByEndpoints,
    this.allowsBlurResampling = false,
  });

  /// Whether the endpoints cover the entire visual range.
  final bool boundedByEndpoints;

  /// Whether the effect fades a child out as its blur grows.
  final bool allowsBlurResampling;

  // Cache geometry on the program, never on an animation or child.
  late final EffectBounds _paintBounds = _EffectGeometry.sample(
    this,
    intervals: boundedByEndpoints ? 1 : _EffectGeometry.sampleCount,
  );
}
