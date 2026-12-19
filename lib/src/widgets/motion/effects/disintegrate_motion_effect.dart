part of '../motion.dart';

final class _DisintegrateMotionEffect extends MotionEffectDelegate implements MotionEffect {
  const new({
    required this.direction,
    super.delay,
    super.duration,
    super.curve,
    super.playback,
    super.onStart,
    super.onEnd,
  });

  final Offset direction;

  @override
  void apply(double progress, EffectTransform transform) {
    transform.disintegrate(progress: progress, direction: direction);
  }
}
