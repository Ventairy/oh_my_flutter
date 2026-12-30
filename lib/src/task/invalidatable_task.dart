part of 'task.dart';

/// Repeats a read if the underlying data changes before the read finishes.
///
/// Pass a function with zero to ten required positional parameters. Each call
/// keeps its arguments and returns a future that delivers only the first
/// current value or error. Calls run independently.
///
/// See the [InvalidatableTask guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/task/invalidatable_task.md).
final class InvalidatableTask<F extends Function> extends Task<F> {
  /// Binds a repeatable read. Supply an [InvalidationToken] to invalidate related tasks together.
  new(super._operation, {this._token});

  final InvalidationToken? _token;
  int _revision = 0;

  /// Discards the outcome of every active attempt on this task alone.
  ///
  /// Several changes during one attempt cause one repeat. Calling this while
  /// idle does not start a read or affect the next call.
  void invalidate() => _revision++;

  @override
  Future<R> _invoke<R>(FutureOr<R> Function() operation) async {
    while (true) {
      final revision = _revision;
      final tokenRevision = _token?._revision;
      bool isCurrent() => revision == _revision && tokenRevision == _token?._revision;

      try {
        final result = await Future<R>.sync(operation);
        if (isCurrent()) return result;
      } on Object {
        if (isCurrent()) rethrow;
      }
    }
  }
}
