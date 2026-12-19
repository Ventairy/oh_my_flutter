part of '../../motion.dart';

final class _ContinuousFloating extends _PeriodicEffect {
  const new({
    this.distance = 8,
    super.period = const Duration(milliseconds: 2400),
    super.curve,
    super.delay,
    super.attack = Duration.zero,
    super.release = const Duration(milliseconds: 300),
  }) : assert(distance > 0 && distance < double.infinity, 'distance must be positive and finite.');

  final double distance;

  @override
  EffectBounds get bounds => EffectBounds(minimumOffset: Offset(0, -distance), maximumOffset: Offset(0, distance));

  @override
  void apply(ContinuousMotionProgress progress, EffectTransform transform) {
    final t = phase(progress.elapsed);
    final amplitude = 16 * distance * progress.weight;
    final y = t < 0.5 ? -amplitude * t * (0.5 - t) : amplitude * (t - 0.5) * (1 - t);
    transform.translate(x: 0, y: y);
  }
}
