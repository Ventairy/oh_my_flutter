part of 'async_queue.dart';

/// Orders writes to each resource while letting different resources progress independently.
///
/// Create one with [AsyncQueue.family]. See the
/// [AsyncQueue guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/async/async_queue.md).
final class AsyncQueueFamily<K> {
  new _();

  final _tails = <K, Future<void>>{};

  /// Selects the queue for [key]. Keep the key stable while work is queued.
  AsyncQueue operator [](K key) => ._(AsyncSlot.keyed(entries: _tails, key: key));
}
