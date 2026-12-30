part of '../task/task.dart';

/// Calls a task whose function takes no arguments.
extension TaskCall0<R> on Task<FutureOr<R> Function()> {
  /// Runs the bound function according to the task's policy.
  Future<R> call() => _invoke<R>(_operation);
}

/// Calls a task whose function takes one argument.
extension TaskCall1<A, R> on Task<FutureOr<R> Function(A)> {
  /// Runs the bound function with [a].
  Future<R> call(A a) => _invoke<R>(() => _operation(a));
}

/// Calls a task whose function takes two arguments.
extension TaskCall2<A, B, R> on Task<FutureOr<R> Function(A, B)> {
  /// Forwards the two arguments in order.
  Future<R> call(A a, B b) => _invoke<R>(() => _operation(a, b));
}

/// Calls a task whose function takes three arguments.
extension TaskCall3<A, B, C, R> on Task<FutureOr<R> Function(A, B, C)> {
  /// Forwards the three arguments in order.
  Future<R> call(A a, B b, C c) => _invoke<R>(() => _operation(a, b, c));
}

/// Calls a task whose function takes four arguments.
extension TaskCall4<A, B, C, D, R> on Task<FutureOr<R> Function(A, B, C, D)> {
  /// Forwards the four arguments in order.
  Future<R> call(A a, B b, C c, D d) => _invoke<R>(() => _operation(a, b, c, d));
}

/// Calls a task whose function takes five arguments.
extension TaskCall5<A, B, C, D, E, R> on Task<FutureOr<R> Function(A, B, C, D, E)> {
  /// Forwards the five arguments in order.
  Future<R> call(A a, B b, C c, D d, E e) => _invoke<R>(() => _operation(a, b, c, d, e));
}

/// Calls a task whose function takes six arguments.
extension TaskCall6<A, B, C, D, E, F, R> on Task<FutureOr<R> Function(A, B, C, D, E, F)> {
  /// Forwards the six arguments in order.
  Future<R> call(A a, B b, C c, D d, E e, F f) => _invoke<R>(() => _operation(a, b, c, d, e, f));
}

/// Calls a task whose function takes seven arguments.
extension TaskCall7<A, B, C, D, E, F, G, R> on Task<FutureOr<R> Function(A, B, C, D, E, F, G)> {
  /// Forwards the seven arguments in order.
  Future<R> call(A a, B b, C c, D d, E e, F f, G g) => _invoke<R>(() => _operation(a, b, c, d, e, f, g));
}

/// Calls a task whose function takes eight arguments.
extension TaskCall8<A, B, C, D, E, F, G, H, R> on Task<FutureOr<R> Function(A, B, C, D, E, F, G, H)> {
  /// Forwards the eight arguments in order.
  Future<R> call(A a, B b, C c, D d, E e, F f, G g, H h) => _invoke<R>(() => _operation(a, b, c, d, e, f, g, h));
}

/// Calls a task whose function takes nine arguments.
extension TaskCall9<A, B, C, D, E, F, G, H, I, R> on Task<FutureOr<R> Function(A, B, C, D, E, F, G, H, I)> {
  /// Forwards the nine arguments in order.
  Future<R> call(A a, B b, C c, D d, E e, F f, G g, H h, I i) =>
      _invoke<R>(() => _operation(a, b, c, d, e, f, g, h, i));
}

/// Calls a task whose function takes ten arguments.
extension TaskCall10<A, B, C, D, E, F, G, H, I, J, R> on Task<FutureOr<R> Function(A, B, C, D, E, F, G, H, I, J)> {
  /// Forwards the ten arguments in order.
  Future<R> call(A a, B b, C c, D d, E e, F f, G g, H h, I i, J j) =>
      _invoke<R>(() => _operation(a, b, c, d, e, f, g, h, i, j));
}
