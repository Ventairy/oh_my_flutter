part of '../effect_transform_test.dart';

class _BlurEffect extends MotionEffectDelegate {
  const new(this.sigma, {this.reveal = false}) : super(duration: const Duration(milliseconds: 200));

  final double sigma;
  final bool reveal;

  @override
  void apply(double progress, EffectTransform transform) {
    transform.blur(reveal ? sigma * (1 - progress) : sigma);
  }
}
