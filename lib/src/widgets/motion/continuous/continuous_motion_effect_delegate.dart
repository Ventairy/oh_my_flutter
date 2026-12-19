part of '../motion.dart';

/// Defines continuous movement using elapsed time and activation strength.
///
/// Implement [apply] and pass the delegate to [ContinuousMotionEffect.custom].
/// Choose attack and release times appropriate for the movement.
///
/// See the [Motion guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/motion.md#create-continuous-movement)
/// for an example that scales a child as it moves.
@immutable
abstract class ContinuousMotionEffectDelegate {
  /// Sets the full-range rise and fall times and optional initial [delay].
  const new({required this.attack, required this.release, this.delay = Duration.zero});

  /// Time to rise from zero to full weight. Zero starts at full strength.
  final Duration attack;

  /// Time to fall from full weight to zero. Zero stops immediately.
  final Duration release;

  /// Time to wait before starting from rest.
  final Duration delay;

  /// Maximum visual extent over all poses. Use an empty bound for fades.
  EffectBounds get bounds;

  /// Applies the pose at [progress] without retaining [transform].
  ///
  /// At zero weight, keep the child at rest. Elapsed and weighted time
  /// remain available across stops. Particle disintegration requires
  /// timed motion.
  void apply(ContinuousMotionProgress progress, EffectTransform transform);
}
