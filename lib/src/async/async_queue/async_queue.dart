import 'dart:async';

import '../async_slot/async_slot.dart';

part 'async_queue_family.dart';

/// Runs tasks in submission order so they can safely share a resource.
///
/// Give each independent resource its own queue. See the
/// [AsyncQueue guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/async/async_queue.md).
final class AsyncQueue {
  /// Creates an independent queue.
  new() : _tail = .new();

  new _(this._tail);

  /// Orders work separately for each equal key.
  static AsyncQueueFamily<K> family<K>() => ._();

  final AsyncSlot<Future<void>> _tail;

  /// Runs [operation] once after earlier tasks on this queue have settled.
  ///
  /// The returned future carries the operation's value or error. Later tasks
  /// can proceed after a failure. A task must never await work queued behind it.
  Future<T> call<T>(FutureOr<T> Function() operation) async {
    final previous = _tail.value;
    final turn = Completer<void>();
    _tail.value = turn.future;
    try {
      await previous;
      return await operation();
    } finally {
      // The next operation waits for completion, even when this one failed.
      if (identical(_tail.value, turn.future)) _tail.value = null;
      turn.complete();
    }
  }
}
