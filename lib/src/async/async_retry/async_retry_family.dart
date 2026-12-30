part of 'async_retry.dart';

/// Groups retries so you can cancel work for one resource or all resources.
///
/// Create one with [AsyncRetry.family]. See the
/// [AsyncRetry guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/async/async_retry.md).
final class AsyncRetryFamily<K> {
  new _(this._policy);

  final _RetryPolicy _policy;
  final _active = <K, Set<_RetryRun<Object?>>>{};

  /// Selects the cancellation group for [key]. Keep the key stable during attempts.
  AsyncRetry operator [](K key) => ._(_policy, AsyncSlot.keyed(entries: _active, key: key));

  /// Cancels every current attempt and allows new attempts.
  void cancelAll() {
    for (final group in _active.values) {
      for (final run in group) {
        run.cancel();
      }
    }
  }
}
