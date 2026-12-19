part of '../motion.dart';

final class _ShakeMotionEffect extends MotionEffectDelegate implements MotionEffect {
  const new({
    required this.offset,
    this.count = 3,
    this.damping = 1,
    super.delay,
    super.duration,
    super.curve,
    super.playback,
    super.onStart,
    super.onEnd,
  }) : assert(count > 0, 'count must be positive.'),
       assert(
         damping >= 0 && damping <= 1,
         'damping must be finite and between zero and one.',
       );

  final Offset offset;

  final int count;

  final double damping;

  @override
  EffectBounds get bounds {
    final absoluteOffset = Offset(offset.dx.abs(), offset.dy.abs());

    return EffectBounds(
      minimumOffset: -absoluteOffset,
      maximumOffset: absoluteOffset,
    );
  }

  @override
  void apply(double progress, EffectTransform transform) {
    final displacement = math.sin(progress * math.pi * count) * (1 - damping * progress);
    transform.translate(
      x: offset.dx * displacement,
      y: offset.dy * displacement,
    );
  }
}
