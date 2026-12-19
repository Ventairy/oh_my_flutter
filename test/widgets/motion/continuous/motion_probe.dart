import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

final class MotionProbe extends ContinuousMotionEffectDelegate {
  const new({
    required this.onSample,
    super.attack = const Duration(milliseconds: 100),
    super.release = const Duration(milliseconds: 200),
    super.delay,
  });

  final ValueChanged<ContinuousMotionProgress> onSample;

  @override
  EffectBounds get bounds => const EffectBounds();

  @override
  void apply(ContinuousMotionProgress progress, EffectTransform transform) {
    onSample(progress);
    transform.fade(1 - progress.weight / 2);
  }
}
