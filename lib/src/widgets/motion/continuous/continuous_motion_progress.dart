part of '../motion.dart';

/// Lets a custom effect adjust its position or speed as movement starts and stops.
///
/// See the [Motion guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/motion.md#create-continuous-movement).
@immutable
final class ContinuousMotionProgress {
  /// Creates a sample for a [ContinuousMotionEffectDelegate].
  const new({required this.elapsed, required this.weightedElapsed, required this.weight})
    : assert(weight >= 0 && weight <= 1, 'weight must be between zero and one.');

  /// Time spent moving, excluding idle and paused time.
  final Duration elapsed;

  /// Time accumulated in proportion to [weight].
  ///
  /// One second at half weight contributes half a second. Use this for
  /// movement that should slow to a stop and hold its final position.
  final Duration weightedElapsed;

  /// Strength from zero at rest to one at full activation.
  final double weight;
}
