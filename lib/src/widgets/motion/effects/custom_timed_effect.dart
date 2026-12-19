part of '../motion.dart';

final class _CustomTimedEffect implements MotionEffect {
  const new(this.delegate);

  final MotionEffectDelegate delegate;

  @override
  Duration get delay => delegate.delay;

  @override
  Duration get duration => delegate.duration;

  @override
  Curve get curve => delegate.curve;

  @override
  MotionPlayback get playback => delegate.playback;

  @override
  VoidCallback? get onStart => delegate.onStart;

  @override
  VoidCallback? get onEnd => delegate.onEnd;

  @override
  EffectBounds? get bounds => delegate.bounds;

  @override
  void apply(double progress, EffectTransform transform) => delegate.apply(progress, transform);
}
