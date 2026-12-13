part of '../../motion.dart';

/// Converts one animation value into staggered progress for successive glyphs.
final class _GlyphTimeline {
  new(_TextMotionApplication application)
    : animation = application.animation,
      effect = application.effect,
      bounds = _EffectGeometry.sample(application.effect) {
    final duration = effect.duration.inMicroseconds;
    final stagger = application.stagger.inMicroseconds;
    loops = !effect.playback.isOnce;
    characterProgressStep = (loops ? stagger % duration : stagger) / duration;
    timelineToEffectRatio = application.timelineDuration.inMicroseconds / duration;
    isLinear = identical(effect.curve, Curves.linear);
    startProgress = effect.curve.transform(0);
    endProgress = effect.curve.transform(1);
  }

  final Animation<double> animation;
  final MotionEffect effect;
  final EffectBounds bounds;
  late final bool loops;
  late final double characterProgressStep;
  late final double timelineToEffectRatio;
  late final bool isLinear;
  late final double startProgress;
  late final double endProgress;

  double _nextCharacterProgress = 0;
  bool _frameIsDismissed = true;

  void prepareFrame() {
    _frameIsDismissed = animation.status.isDismissed;
    if (_frameIsDismissed) {
      return;
    }
    if (loops) {
      final progress = animation.value;
      _nextCharacterProgress = progress >= 1 ? 0 : progress;
      return;
    }
    _nextCharacterProgress = animation.value * timelineToEffectRatio;
  }

  void applyNext(EffectTransform transform) => effect.apply(_nextProgress(), transform);

  double _nextProgress() {
    if (_frameIsDismissed) {
      return startProgress;
    }

    final progress = _nextCharacterProgress;
    _nextCharacterProgress -= characterProgressStep;
    if (loops) {
      if (_nextCharacterProgress < 0) {
        _nextCharacterProgress += 1;
      }
      return isLinear ? progress : effect.curve.transform(progress);
    }
    if (progress <= precisionErrorTolerance) {
      return startProgress;
    }
    if (progress >= 1 - precisionErrorTolerance) {
      return endProgress;
    }
    return isLinear ? progress : effect.curve.transform(progress);
  }
}
