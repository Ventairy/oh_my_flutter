part of '../motion.dart';

final class _MoveMotionEffect extends MotionEffectDelegate implements MotionEffect {
  const new({
    required this.begin,
    required this.end,
    super.delay,
    super.duration,
    super.curve,
    super.playback,
    super.onStart,
    super.onEnd,
  });

  final Offset begin;

  final Offset end;

  @override
  void apply(double progress, EffectTransform transform) {
    transform.translate(
      x: begin.dx + (end.dx - begin.dx) * progress,
      y: begin.dy + (end.dy - begin.dy) * progress,
    );
  }
}
