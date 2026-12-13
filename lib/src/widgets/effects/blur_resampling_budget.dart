import 'package:flutter/foundation.dart';

/// Limits reduced-resolution blurs to one outgoing and incoming pair at a time.
@internal
final class BlurResamplingBudget {
  /// The budget shared by the render objects in one pipeline.
  factory forPipeline(Object pipeline) => _budgets[pipeline] ??= BlurResamplingBudget._();

  new _();

  static final _budgets = Expando<BlurResamplingBudget>();
  int _active = 0;

  /// Records another visible blur.
  void add() => _active++;

  /// Removes a blur that has finished or left the render tree.
  void remove() {
    assert(_active > 0, 'Register a blur before removing it.');
    _active--;
  }

  /// Whether newly active blurs can use the reduced-resolution path.
  bool get canResample => _active <= 2;
}
