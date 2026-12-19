part of '../motion/motion.dart';

/// Conservative paint bounds shared by widgets, individual glyphs and particles.
abstract final class _EffectGeometry {
  static const sampleCount = 64;

  static List<EffectBounds> boundsFor({
    required List<_MotionApplication> applications,
    required _ContinuousApplication? continuous,
  }) => [
    if (continuous != null) continuous.effect.bounds,
    for (final (:effect, animation: _) in applications)
      if (effect is DrivenEffect) effect._paintBounds else sample(effect),
  ];

  // Start with the declared extremes so narrow peaks between samples are covered.
  static EffectBounds sample(MotionEffect effect, {int intervals = sampleCount}) {
    final declared = effect.bounds ?? const EffectBounds();
    final isLinear = identical(effect.curve, Curves.linear);
    final transform = EffectTransform._();
    var minimumTranslationX = math.min<double>(0, declared.minimumOffset.dx);
    var minimumTranslationY = math.min<double>(0, declared.minimumOffset.dy);
    var maximumTranslationX = math.max<double>(0, declared.maximumOffset.dx);
    var maximumTranslationY = math.max<double>(0, declared.maximumOffset.dy);
    var maximumScale = math.max<double>(1, declared.maximumScale);
    var maximumRotationDegrees = declared.maximumRotationDegrees;
    var maximumBlurSigma = declared.maximumBlurSigma;
    for (var index = 0; index <= intervals; index += 1) {
      final timelineProgress = index / intervals;
      final progress = isLinear ? timelineProgress : effect.curve.transform(timelineProgress);
      transform._reset();
      effect.apply(progress, transform);
      minimumTranslationX = math.min(minimumTranslationX, transform._translationX);
      minimumTranslationY = math.min(minimumTranslationY, transform._translationY);
      maximumTranslationX = math.max(maximumTranslationX, transform._translationX);
      maximumTranslationY = math.max(maximumTranslationY, transform._translationY);
      maximumScale = math.max(maximumScale, transform._scale.abs());
      maximumBlurSigma = math.max(
        maximumBlurSigma,
        _EffectBlur.combine(transform._recordedBlurSigma * transform._scale.abs(), transform._blurSigma),
      );
      maximumRotationDegrees = math.max(maximumRotationDegrees, transform._rotationDegrees.abs());
    }
    return EffectBounds(
      minimumOffset: Offset(minimumTranslationX, minimumTranslationY),
      maximumOffset: Offset(maximumTranslationX, maximumTranslationY),
      maximumScale: maximumScale,
      maximumRotationDegrees: maximumRotationDegrees,
      maximumBlurSigma: maximumBlurSigma,
    );
  }

  static Rect paintBoundsFor(Size size, Iterable<EffectBounds> effectBounds, {bool includeBlur = true}) {
    var maximumScale = 1.0;
    var horizontalMotion = 0.0;
    var verticalMotion = 0.0;
    var maximumRotationDegrees = 0.0;
    var maximumBlurSigma = 0.0;
    for (final bounds in effectBounds) {
      horizontalMotion += bounds._maximumAbsoluteTranslationX;
      verticalMotion += bounds._maximumAbsoluteTranslationY;
      maximumScale *= math.max(1, bounds.maximumScale);
      maximumRotationDegrees += bounds.maximumRotationDegrees;
      maximumBlurSigma = _EffectBlur.combine(
        maximumBlurSigma * math.max(1, bounds.maximumScale),
        bounds.maximumBlurSigma,
      );
    }
    final blurOutset = includeBlur ? _EffectBlur.outset(maximumBlurSigma) : 0.0;
    if (maximumRotationDegrees > 0) {
      final halfWidth = size.width / 2;
      final halfHeight = size.height / 2;
      final radius = math.sqrt(halfWidth * halfWidth + halfHeight * halfHeight);
      final radians = math.min(maximumRotationDegrees, 90) * math.pi / 180;
      final cosine = math.cos(radians);
      final sine = math.sin(radians);
      final horizontalRadius = radians >= math.atan2(halfHeight, halfWidth)
          ? radius
          : cosine * halfWidth + sine * halfHeight;
      final verticalRadius = radians >= math.atan2(halfWidth, halfHeight)
          ? radius
          : cosine * halfHeight + sine * halfWidth;
      final horizontalOutset = (horizontalRadius + horizontalMotion + sine * verticalMotion) * maximumScale - halfWidth;
      final verticalOutset = (verticalRadius + verticalMotion + sine * horizontalMotion) * maximumScale - halfHeight;
      return Rect.fromLTRB(
        -horizontalOutset,
        -verticalOutset,
        size.width + horizontalOutset,
        size.height + verticalOutset,
      ).inflate(blurOutset);
    }
    final horizontalOutset = horizontalMotion * maximumScale + size.width * (maximumScale - 1) / 2;
    final verticalOutset = verticalMotion * maximumScale + size.height * (maximumScale - 1) / 2;
    return Rect.fromLTRB(
      -horizontalOutset,
      -verticalOutset,
      size.width + horizontalOutset,
      size.height + verticalOutset,
    ).inflate(blurOutset);
  }
}
