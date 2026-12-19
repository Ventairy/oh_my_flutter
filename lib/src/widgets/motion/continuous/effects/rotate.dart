part of '../../motion.dart';

final class _ContinuousRotate extends ContinuousMotionEffectDelegate implements ContinuousMotionEffect {
  const new({
    this.degreesPerSecond = 360,
    super.attack = const Duration(milliseconds: 200),
    super.release = const Duration(milliseconds: 300),
  }) : assert(
         degreesPerSecond > double.negativeInfinity && degreesPerSecond < double.infinity,
         'degreesPerSecond must be finite.',
       );

  final double degreesPerSecond;

  @override
  EffectBounds get bounds => const EffectBounds(maximumRotationDegrees: 360);

  @override
  void apply(ContinuousMotionProgress progress, EffectTransform transform) {
    transform.rotate(degreesAt(progress.weightedElapsed));
  }

  double degreesAt(Duration time) => (time.inMicroseconds * degreesPerSecond / Duration.microsecondsPerSecond) % 360;
}
