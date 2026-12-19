part of '../../motion.dart';

final class _ContinuousPulseFade extends _PeriodicEffect {
  const new({
    this.minOpacity = 0.5,
    super.period = const Duration(seconds: 2),
    super.curve,
    super.delay,
    super.attack = Duration.zero,
    super.release = const Duration(milliseconds: 200),
  }) : assert(minOpacity >= 0 && minOpacity <= 1, 'minOpacity must be between zero and one.');

  final double minOpacity;

  @override
  EffectBounds get bounds => const EffectBounds();

  @override
  void apply(ContinuousMotionProgress progress, EffectTransform transform) {
    final wave = (1 - math.cos(2 * math.pi * phase(progress.elapsed))) / 2;
    transform.fade(1 - (1 - minOpacity) * wave * progress.weight);
  }
}
