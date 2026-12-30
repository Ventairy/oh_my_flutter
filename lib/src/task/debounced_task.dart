part of 'task.dart';

/// Runs a function with the latest arguments after calls pause.
///
/// Pass a function with zero to ten required positional parameters. Call the
/// task like that function. Calls during the delay receive the same final
/// value or error.
///
/// See the [DebouncedTask guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/task/debounced_task.md).
final class DebouncedTask<F extends Function> extends Task<F> {
  /// Restarts the wait of [delay] after each call.
  ///
  /// With [switchLatest] enabled, a new call cancels any results still
  /// awaited from earlier runs. Set it to false to let them finish separately.
  new(super._operation, {required Duration delay, bool switchLatest = true})
    : _debounce = AsyncDebouncer(delay: delay, switchLatest: switchLatest);

  final AsyncDebouncer<Object?> _debounce;

  /// Cancels outstanding results with a [DebouncerCanceledException].
  ///
  /// Work already started can finish. Its result is ignored and the task
  /// remains available for new calls.
  void cancel() => _debounce.cancel();

  @override
  Future<R> _invoke<R>(FutureOr<R> Function() operation) async {
    // Only the call extension knows R. All calls share the same bound function.
    return (await _debounce(operation)) as R;
  }
}
