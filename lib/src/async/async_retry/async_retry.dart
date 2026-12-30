import 'dart:async';

import '../../exceptions/retry_canceled_exception.dart';
import '../async_slot/async_slot.dart';

part '_retry_policy.dart';
part '_retry_run.dart';
part 'async_retry_family.dart';

/// Tries recoverable operations again until they succeed or you cancel them.
///
/// Use only for work that is safe to repeat. Each call runs independently.
/// See the [AsyncRetry guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/async/async_retry.md).
final class AsyncRetry {
  /// Schedules retries using the duration returned by [delay].
  ///
  /// The first attempt starts immediately. After each eligible failure, [delay]
  /// receives the retry number, starting at one. Return a nonnegative duration.
  /// Zero schedules the retry for the next event loop turn.
  ///
  /// By default every [Exception] is eligible and attempts are unlimited.
  /// [maxAttempts] includes the first call. Use [when] to filter exceptions.
  new({
    required Duration Function(int retryNumber) delay,
    int? maxAttempts,
    bool Function(Exception error)? when,
  }) : _policy = .new(delay: delay, maxAttempts: maxAttempts, when: when),
       _runs = .new();

  new _(this._policy, this._runs);

  /// Groups independent attempts by key for cancellation.
  ///
  /// [delay], [maxAttempts] and [when] work as in [AsyncRetry.new].
  static AsyncRetryFamily<K> family<K>({
    required Duration Function(int retryNumber) delay,
    int? maxAttempts,
    bool Function(Exception error)? when,
  }) => ._(_RetryPolicy(delay: delay, maxAttempts: maxAttempts, when: when));

  final _RetryPolicy _policy;
  final AsyncSlot<Set<_RetryRun<Object?>>> _runs;

  /// Starts [operation] immediately and repeats it on eligible failures.
  ///
  /// Each call delivers its own value or final error, even on the same key.
  Future<T> call<T>(FutureOr<T> Function() operation) async {
    final run = _RetryRun<T>(operation: operation, policy: _policy);
    final active = (_runs.value ??= {})..add(run);
    try {
      return await run.start();
    } finally {
      active.remove(run);
      if (active.isEmpty) _runs.value = null;
    }
  }

  /// Stops current attempts and allows new work later.
  ///
  /// On a family member this affects every active call for its key.
  ///
  /// Waiters receive [RetryCanceledException]. Already started work can
  /// finish, but its result is discarded and it will never be retried.
  void cancel() {
    final active = _runs.value;
    if (active == null) return;
    for (final run in active) {
      run.cancel();
    }
  }
}
