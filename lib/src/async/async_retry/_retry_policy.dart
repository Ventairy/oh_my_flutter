part of 'async_retry.dart';

final class _RetryPolicy {
  new({required this._delay, required this._maxAttempts, required this._when})
    : assert(_maxAttempts == null || _maxAttempts > 0, 'maxAttempts must be positive.');

  final Duration Function(int retryNumber) _delay;
  final int? _maxAttempts;
  final bool Function(Exception error)? _when;

  bool allows(Object error, {required int attempt}) =>
      error is Exception && attempt != _maxAttempts && (_when?.call(error) ?? true);

  Duration delayFor(int retryNumber) {
    final delay = _delay(retryNumber);
    assert(!delay.isNegative, 'The delay must not be negative.');
    return delay;
  }
}
