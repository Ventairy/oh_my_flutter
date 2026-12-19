part of '../../motion.dart';

sealed class _PeriodicEffect extends ContinuousMotionEffectDelegate implements ContinuousMotionEffect {
  const new({
    required this.period,
    required super.attack,
    required super.release,
    this.curve = Curves.linear,
    super.delay,
  });

  final Duration period;
  final Curve curve;

  double phase(Duration elapsed) {
    final fraction = (elapsed.inMicroseconds % period.inMicroseconds) / period.inMicroseconds;
    return curve.transform(fraction).clamp(0.0, 1.0);
  }
}
