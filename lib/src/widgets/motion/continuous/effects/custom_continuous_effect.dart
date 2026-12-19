part of '../../motion.dart';

final class _CustomContinuousEffect implements ContinuousMotionEffect {
  const new(this.delegate);

  final ContinuousMotionEffectDelegate delegate;

  @override
  Duration get attack => delegate.attack;

  @override
  Duration get release => delegate.release;

  @override
  Duration get delay => delegate.delay;

  @override
  EffectBounds get bounds => delegate.bounds;

  @override
  void apply(ContinuousMotionProgress progress, EffectTransform transform) => delegate.apply(progress, transform);
}
