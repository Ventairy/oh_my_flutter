import 'dart:async';

import '../async_slot/async_slot.dart';

part 'async_join_family.dart';

/// Lets callers wait for one operation, such as a location lookup.
///
/// Each call after completion starts fresh. See the
/// [AsyncJoin guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/async/async_join.md).
final class AsyncJoin<T> {
  /// Creates an independent join for one logical operation.
  new() : _pending = .new();

  new _(this._pending);

  /// Shares overlapping work independently for each equal key.
  static AsyncJoinFamily<K, V> family<K, V>() => ._();

  final AsyncSlot<Future<T>> _pending;

  /// The active future, or null when idle. Reading this never starts work.
  Future<T>? get pending => _pending.value;

  /// Starts [operation] if idle or returns the existing future.
  ///
  /// The first caller supplies the work and its arguments. All callers receive
  /// the same result or error. The operation must never wait on itself.
  Future<T> call(FutureOr<T> Function() operation) {
    final current = pending;
    if (current != null) return current;

    // Publish before invoking user code so a synchronous join sees this work.
    final result = Completer<T>();
    final shared = result.future.whenComplete(() {
      _pending.value = null;
    });
    _pending.value = shared;
    result.complete(Future<T>.sync(operation));
    return shared;
  }
}
