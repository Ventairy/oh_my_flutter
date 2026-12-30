part of 'task.dart';

/// Refreshes related reads together when their source data changes.
///
/// Pass one token to each [InvalidatableTask] that reads the affected data.
/// Keep it for as long as those tasks should react to the same changes.
///
/// See the [InvalidationToken guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/task/invalidation_token.md).
final class InvalidationToken {
  int _revision = 0;

  /// Marks all active reads using this token as stale.
  ///
  /// Each affected read runs again after its current attempt finishes.
  /// Idle tasks stay idle.
  void invalidate() => _revision++;
}
