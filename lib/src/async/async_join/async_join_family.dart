part of 'async_join.dart';

/// Shares active requests by key while allowing different keys to run concurrently.
///
/// Create one with [AsyncJoin.family]. See the
/// [AsyncJoin guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/async/async_join.md).
final class AsyncJoinFamily<K, T> {
  new _();

  final _active = <K, Future<T>>{};

  /// Selects the operation for [key] without starting work.
  ///
  /// Keep equality and hash codes stable until the work finishes.
  AsyncJoin<T> operator [](K key) => ._(AsyncSlot.keyed(entries: _active, key: key));
}
