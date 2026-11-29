import 'dart:async';

/// Runs tasks in submission order so they can safely share a resource.
///
/// Give each independent resource its own queue. See the
/// [AsyncQueue guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/async_queue.md).
final class AsyncQueue {
  Future<void> _tail = Future<void>.value();

  /// Runs [operation] once after earlier tasks on this queue have settled.
  ///
  /// The returned future carries the operation's value or error. Later tasks
  /// can proceed after a failure. A running task must not await another task
  /// enqueued on the same instance.
  Future<T> enqueue<T>(FutureOr<T> Function() operation) {
    final result = _tail.then<T>((_) => operation());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}
