import 'dart:async';

import '../../exceptions/debouncer_canceled_exception.dart';

/// Waits for a pause before running the latest request, such as a search.
///
/// Calls made during the delay share a future. Every caller in that burst
/// receives the value or error of its last callback.
///
/// See the [AsyncDebouncer guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/async/async_debouncer.md).
final class AsyncDebouncer<T> {
  /// Waits for [delay] after the most recent call.
  new({required this.delay, this.switchLatest = true}) : assert(!delay.isNegative, 'The delay must not be negative.');

  /// Time without another call before the latest callback starts.
  final Duration delay;

  /// Whether a new call cancels the results of callbacks already running.
  ///
  /// When false, earlier callbacks can still deliver their own results.
  final bool switchLatest;

  ({Timer timer, Completer<T> result})? _pending;
  final _running = <Completer<T>>{};

  /// Schedules [operation], replacing any callback still waiting to start.
  ///
  /// With [switchLatest] enabled, callers waiting for a previous running
  /// callback receive a [DebouncerCanceledException].
  Future<T> call(FutureOr<T> Function() operation) {
    if (switchLatest) _cancelRunning();

    _pending?.timer.cancel();
    final result = _pending?.result ?? Completer<T>();
    _pending = (timer: Timer(delay, () => _run(operation, result)), result: result);
    return result.future;
  }

  /// Cancels pending and running results and allows a new call immediately.
  ///
  /// Waiters receive a [DebouncerCanceledException]. Work that has already
  /// started can finish, but its eventual value or error is discarded.
  void cancel() {
    _pending?.timer.cancel();
    _pending?.result.completeError(const DebouncerCanceledException(), StackTrace.current);
    _pending = null;
    _cancelRunning();
  }

  void _cancelRunning() {
    if (_running.isEmpty) return;
    final stackTrace = StackTrace.current;
    for (final result in _running) {
      result.completeError(const DebouncerCanceledException(), stackTrace);
    }
    _running.clear();
  }

  Future<void> _run(FutureOr<T> Function() operation, Completer<T> result) async {
    _pending = null;
    _running.add(result);
    try {
      final value = await operation();
      if (_running.remove(result)) result.complete(value);
    } on Object catch (error, stackTrace) {
      if (_running.remove(result)) result.completeError(error, stackTrace);
    }
  }
}
