part of '../../motion.dart';

final class _ContinuousShake extends ContinuousMotionEffectDelegate implements ContinuousMotionEffect {
  const new({
    required this.offset,
    this.frequency = 6,
    super.attack = const Duration(milliseconds: 50),
    super.release = const Duration(milliseconds: 250),
  }) : assert(frequency > 0 && frequency < double.infinity, 'frequency must be positive and finite.');

  final Offset offset;
  final double frequency;

  @override
  EffectBounds get bounds {
    final extent = Offset(offset.dx.abs(), offset.dy.abs());
    return EffectBounds(minimumOffset: -extent, maximumOffset: extent);
  }

  @override
  void apply(ContinuousMotionProgress progress, EffectTransform transform) {
    final cycles = progress.elapsed.inMicroseconds * frequency / Duration.microsecondsPerSecond;
    final displacement = math.sin(2 * math.pi * cycles) * progress.weight;
    transform.translate(x: offset.dx * displacement, y: offset.dy * displacement);
  }
}
