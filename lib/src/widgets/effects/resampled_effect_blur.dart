import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// Limits cold Skia shader variants by keeping the reduced Gaussian radius fixed.
@internal
final class ResampledEffectBlur {
  /// Keeps the most recently used filter available between layer updates.
  new();

  static const _physicalKernelSigma = 1.8;
  static const _minimumReducedPixels = 6.0;

  double _sigma = 0;
  double _pixelsPerUnit = 0;
  ui.ImageFilter? _current;
  late ui.ImageFilter _kernel;

  /// Selects a filter from the current transform into the view's physical pixels.
  ui.ImageFilter? filterFor(RenderBox box, double sigma) {
    final view = box.owner?.rootNode;
    if (view is! RenderView || !box.hasSize) return null;
    // An explicit RenderView target includes its display density in the matrix.
    final transform = box.getTransformTo(view)..setTranslationRaw(0, 0, 0);
    final scale = MatrixUtils.getAsScale(transform);
    if (scale == null || scale <= 0 || !scale.isFinite) return null;
    return filter(sigma: sigma, pixelsPerUnit: scale, shortestSide: box.size.shortestSide);
  }

  /// Returns a filter that resamples before blurring, if enough pixels remain.
  ///
  /// Use the current physical [pixelsPerUnit] so the reduced kernel retains
  /// its intended size across display densities and ancestor transforms.
  ui.ImageFilter? filter({
    required double sigma,
    required double pixelsPerUnit,
    required double shortestSide,
  }) {
    final physicalSigma = sigma * pixelsPerUnit;
    // Area sampling and linear reconstruction add variance. Subtract it
    // before applying the residual Gaussian at a smaller raster scale.
    final divisor = math.sqrt(
      (physicalSigma * physicalSigma + 1 / 12) / (_physicalKernelSigma * _physicalKernelSigma + 1 / 4),
    );
    if (divisor <= 1 || !divisor.isFinite || shortestSide * pixelsPerUnit < divisor * _minimumReducedPixels) {
      return null;
    }
    if (_sigma == sigma && _pixelsPerUnit == pixelsPerUnit) return _current;

    if (_pixelsPerUnit != pixelsPerUnit) {
      final reducedSigma = _physicalKernelSigma / pixelsPerUnit;
      _kernel = ui.ImageFilter.blur(
        sigmaX: reducedSigma,
        sigmaY: reducedSigma,
        tileMode: ui.TileMode.decal,
      );
      _pixelsPerUnit = pixelsPerUnit;
    }
    _sigma = sigma;
    return _current = ui.ImageFilter.compose(
      inner: ui.ImageFilter.compose(
        inner: _resize(1 / divisor, ui.FilterQuality.medium),
        outer: _kernel,
      ),
      outer: _resize(divisor, ui.FilterQuality.low),
    );
  }

  static ui.ImageFilter _resize(double scale, ui.FilterQuality quality) => ui.ImageFilter.matrix(
    Float64List(16)
      ..[0] = scale
      ..[5] = scale
      ..[10] = 1
      ..[15] = 1,
    filterQuality: quality,
  );
}
