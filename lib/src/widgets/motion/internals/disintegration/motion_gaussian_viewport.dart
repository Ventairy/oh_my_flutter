part of '../../motion.dart';

/// Negotiates the padded particle texture. Android can also reserve one row
/// outside the visible image to signal when the first frame is ready.
final class _MotionGaussianViewport {
  const new _({
    required this.width,
    required this.height,
    required this.padding,
    required this.legacyAndroid,
    required this.fullDensityAndroid,
    required this.needsProbe,
  });

  final int width;
  final int height;
  final int padding;
  final bool legacyAndroid;
  final bool fullDensityAndroid;
  final bool needsProbe;

  int get textureWidth => needsProbe ? math.max(width, _MotionTextureReadiness.androidProbeWidth) : width;
  int get textureHeight => height + (needsProbe ? _nativeGaussianProbeRows : 0);

  static const int _maximumNativeGaussianPixels = 640 * 1024;
  static const int _minimumLegacyGaussianPixels = 192 * 1024;
  static const double _legacyGaussianSplitSigma = 4 / .999;
  static const double _fullDensityGaussianSplitSigma = 8 / .9;
  static const int _maximumLegacyGaussianPixels = 320 * 1024;
  static const _nativeGaussianProbeRows = 1;
  static const maximumSigma = 4.0;

  static _MotionGaussianViewport? fit({
    required Size outputSize,
    required double capturePixelRatio,
    required double devicePixelRatio,
    required double blurOutset,
    required bool androidReadinessProbe,
    required bool allowSkiaAndroid,
  }) {
    if (blurOutset <= 0 || blurOutset > _EffectBlur.outset(maximumSigma)) return null;
    final managedDensity =
        devicePixelRatio >= capturePixelRatio * 1.5 &&
        outputSize.width * outputSize.height * devicePixelRatio * devicePixelRatio >= 1500000;
    // The rounded halo must imply a peak large enough to enter the native reduced grid.
    final minimumPeakSigma = (blurOutset - 1) * capturePixelRatio / 3;
    final legacyAndroid =
        !managedDensity &&
        allowSkiaAndroid &&
        devicePixelRatio == capturePixelRatio &&
        devicePixelRatio <= 2 &&
        minimumPeakSigma >= _legacyGaussianSplitSigma;
    final fullDensityAndroid =
        allowSkiaAndroid &&
        devicePixelRatio == capturePixelRatio &&
        devicePixelRatio <= 3 &&
        minimumPeakSigma > _fullDensityGaussianSplitSigma;
    if (!managedDensity && !legacyAndroid && !fullDensityAndroid) return null;
    final padding = (blurOutset * capturePixelRatio).ceil();
    final width = (outputSize.width * capturePixelRatio).ceil() + padding * 2;
    final height = (outputSize.height * capturePixelRatio).ceil() + padding * 2;
    final viewport = _MotionGaussianViewport._(
      width: width,
      height: height,
      padding: padding,
      legacyAndroid: legacyAndroid,
      fullDensityAndroid: fullDensityAndroid,
      needsProbe: androidReadinessProbe && !legacyAndroid,
    );
    return viewport._fitsBudget ? viewport : null;
  }

  bool get _fitsBudget {
    const limit = _MotionDisintegrationBounds._maximumRasterDimension;
    if (textureWidth > limit || textureHeight > limit) return false;
    final pixels = textureWidth * textureHeight;
    if (pixels > _maximumNativeGaussianPixels) return false;
    if (legacyAndroid && (pixels < _minimumLegacyGaussianPixels || pixels > _maximumLegacyGaussianPixels)) {
      return false;
    }
    return !fullDensityAndroid || pixels >= _MotionDisintegrationBounds._maximumRasterPixels;
  }

  _MotionGaussianViewport? forAndroidQueue({required bool managed, required double devicePixelRatio}) {
    if (managed == !legacyAndroid) return this;
    if (!managed || devicePixelRatio != 2) return null;

    // The small Skia texture can use the managed queue if its probe also fits.
    final expandedHeight = height + _nativeGaussianProbeRows;
    if (expandedHeight > _MotionDisintegrationBounds._maximumRasterDimension ||
        width * expandedHeight > _maximumLegacyGaussianPixels) {
      return null;
    }
    return _MotionGaussianViewport._(
      width: width,
      height: height,
      padding: padding,
      legacyAndroid: false,
      fullDensityAndroid: true,
      needsProbe: true,
    );
  }

  bool matches(Map<String, Object?>? result) {
    if (result case {
      'nativeGaussian': true,
      'textureId': int _,
      'handle': int _,
      'textureWidth': final int actualWidth,
      'textureHeight': final int actualHeight,
    }) {
      return actualWidth == textureWidth &&
          actualHeight == textureHeight &&
          (result['legacyGaussian'] == true) == legacyAndroid &&
          (result['fullDensityGaussian'] == true) == fullDensityAndroid &&
          result['probeWidth'] == (needsProbe ? _MotionTextureReadiness.androidProbeWidth : null) &&
          result['contentTop'] == (needsProbe ? _nativeGaussianProbeRows : null);
    }
    return false;
  }
}
