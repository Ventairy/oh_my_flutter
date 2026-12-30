import 'dart:async';

import '../async/async_debouncer/async_debouncer.dart';
import '../async/async_retry/async_retry.dart';
import '../exceptions/debouncer_canceled_exception.dart';
import '../exceptions/retry_canceled_exception.dart';

part '../extensions/task_calls.dart';
part 'debounced_task.dart';
part 'invalidatable_task.dart';
part 'invalidation_token.dart';
part 'retryable_task.dart';

/// Preserves a bound function's signature across execution policies.
sealed class Task<F extends Function> {
  /// Keeps the same function for every invocation.
  new(this._operation);

  final F _operation;

  // The call extensions bind the arguments before a policy schedules the work.
  Future<R> _invoke<R>(FutureOr<R> Function() operation);
}
