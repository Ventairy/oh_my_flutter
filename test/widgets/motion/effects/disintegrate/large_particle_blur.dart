import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

class LargeParticleBlur extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..disintegrate(progress: 0.25, direction: const Offset(1, -0.6))
      ..blur(2 + 2 * progress);
  }
}
