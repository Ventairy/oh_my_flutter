part of '../text_motion_test.dart';

class _ProbeMotionEffect extends MotionEffectDelegate {
  const new({required super.duration}) : super(playback: MotionPlayback.loop);

  @override
  void apply(double progress, EffectTransform transform) {
    transform.translate(x: progress, y: 0);
  }
}
