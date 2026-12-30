part of 'task.dart';

/// Repeats a failed operation with the same arguments until it succeeds or stops.
///
/// Pass a function with zero to ten required positional parameters. Call the
/// task like that function to receive a future. Each call retries independently.
/// Use only for work that is safe to repeat.
///
/// See the [RetryableTask guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/task/retryable_task.md).
final class RetryableTask<F extends Function> extends Task<F> {
  /// Binds an operation that starts as soon as the task is called.
  ///
  /// [delay] receives the retry number, starting at one, and must return a
  /// nonnegative duration. [maxAttempts] includes the first attempt.
  /// By default the task retries every [Exception] without a limit.
  /// Use [when] to select recoverable exceptions.
  new(
    super._operation, {
    required Duration Function(int retryNumber) delay,
    int? maxAttempts,
    bool Function(Exception error)? when,
  }) : _retry = AsyncRetry(delay: delay, maxAttempts: maxAttempts, when: when);

  final AsyncRetry _retry;

  /// Stops all current retry cycles with a [RetryCanceledException].
  ///
  /// Already started work can finish, but its result is ignored. New calls
  /// can start immediately.
  void cancel() => _retry.cancel();

  @override
  Future<R> _invoke<R>(FutureOr<R> Function() operation) => _retry(operation);
}
