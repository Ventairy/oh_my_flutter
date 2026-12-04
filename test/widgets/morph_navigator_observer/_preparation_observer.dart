part of '../morph_navigator_observer_test.dart';

final class _PreparationObserver extends MorphNavigatorObserver {
  final pairs = <(Route<dynamic>, Route<dynamic>)>[];
  final starts = <(Route<Object?>, Route<Object?>, MorphMatchOperation)>[];
  VoidCallback? onPreparing;
  VoidCallback? onPrepared;

  @override
  void willPrepareFlights({
    required Route<Object?> from,
    required Route<Object?> to,
    required MorphMatchOperation operation,
  }) {
    starts.add((from, to, operation));
    onPreparing?.call();
  }

  @override
  void didPrepareFlights({required Route<dynamic> from, required Route<dynamic> to}) {
    pairs.add((from, to));
    onPrepared?.call();
  }
}
