part of 'async_retry.dart';

final class _RetryRun<T> {
  new({required this._operation, required this._policy});

  final FutureOr<T> Function() _operation;
  final _RetryPolicy _policy;
  final _result = Completer<T>();

  Timer? _timer;
  int _attempts = 0;

  Future<T> start() {
    unawaited(_attempt());
    return _result.future;
  }

  void cancel() {
    if (_result.isCompleted) return;
    _timer?.cancel();
    _result.completeError(const RetryCanceledException());
  }

  Future<void> _attempt() async {
    _attempts++;
    try {
      final value = await Future<T>.sync(_operation);
      if (!_result.isCompleted) _result.complete(value);
    } on Object catch (error, stackTrace) {
      if (_result.isCompleted) return;
      _retryOrFail(error, stackTrace);
    }
  }

  void _retryOrFail(Object error, StackTrace stackTrace) {
    try {
      // Either policy callback can cancel this run before it returns.
      final shouldRetry = _policy.allows(error, attempt: _attempts);
      if (_result.isCompleted) return;
      if (!shouldRetry) {
        _result.completeError(error, stackTrace);
        return;
      }

      final delay = _policy.delayFor(_attempts);
      if (!_result.isCompleted) _timer = Timer(delay, _attempt);
    } on Object catch (policyError, policyStack) {
      if (!_result.isCompleted) _result.completeError(policyError, policyStack);
    }
  }
}
