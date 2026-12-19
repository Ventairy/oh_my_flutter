part of '../effect_bounds_test.dart';

class _BoundedMotionEffect extends MotionEffectDelegate {
  const new(this._bounds);

  final EffectBounds _bounds;

  @override
  EffectBounds get bounds => _bounds;

  @override
  void apply(double progress, EffectTransform transform) {}
}
