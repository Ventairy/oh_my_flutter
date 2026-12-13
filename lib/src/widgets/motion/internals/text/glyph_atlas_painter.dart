part of '../../motion.dart';

/// Draws prepared glyph buffers in text order, batching compatible blur runs.
final class _GlyphAtlasPainter {
  static const int _minimumEqualBlurGlyphs = 16;

  final blur = _EffectBlur();
  _MotionPackedTextBlur? _packedBlur;
  late final _sparseBlur = _MotionSparseTextBlur();
  _MotionShaderTextBlur? _shaderBlur;
  bool _shaderBlurUnavailable = false;
  bool usedShader = false;
  final Paint _atlasPaint = Paint()..filterQuality = FilterQuality.low;
  final Paint _filteredAtlasPaint = Paint()..filterQuality = FilterQuality.low;
  late double _paddingPixels;
  late double _devicePixelRatio;
  late bool _shaderSafe;

  void configure(_GlyphAtlas atlas, TextStyle style, double devicePixelRatio) {
    _paddingPixels = atlas.paddingPixels.toDouble();
    _devicePixelRatio = devicePixelRatio;
    // Paints and shadows can extend outside the padded sprite sampled by the shader.
    _shaderSafe =
        style.foreground == null &&
        style.background == null &&
        style.backgroundColor == null &&
        !(style.shadows?.isNotEmpty ?? false);
  }

  void releaseAtlas() {
    _shaderBlur?.dispose();
    _shaderBlur = null;
    usedShader = false;
  }

  void resetPacking() => _packedBlur = null;

  void paint(
    Canvas canvas,
    ui.Image atlas,
    Float32List transforms,
    Float32List rects,
    Int32List? colors, {
    required int filterRuns,
    required Float64List? sigmas,
  }) {
    usedShader = false;
    if (filterRuns == 0) {
      _paintGlyphAtlasRange(canvas, atlas, transforms, rects, colors, start: 0, end: rects.length ~/ 4);
      return;
    }
    _paintFilteredAtlas(canvas, atlas, transforms, rects, colors, filterRuns: filterRuns, sigmas: sigmas!);
  }

  void _paintGlyphAtlasRange(
    Canvas canvas,
    ui.Image atlas,
    Float32List transforms,
    Float32List rects,
    Int32List? colors, {
    required int start,
    required int end,
    double sigma = 0,
  }) {
    var first = start;
    var stop = end;
    if (sigma == 0 && colors != null) {
      while (first < stop && colors[first] == 0) {
        first++;
      }
      if (first == stop) return;
      while (colors[stop - 1] == 0) {
        stop--;
      }
    }

    final paint = sigma > 0 ? (_filteredAtlasPaint..imageFilter = blur.filter(sigma)) : _atlasPaint;
    if (first == 0 && stop * 4 == rects.length) {
      canvas.drawRawAtlas(atlas, transforms, rects, colors, colors == null ? null : BlendMode.srcIn, null, paint);
      return;
    }
    _EffectBlur.drawAtlasRange(canvas, atlas, transforms, rects, colors, paint, start: first, end: stop);
  }

  void _paintFilteredAtlas(
    Canvas canvas,
    ui.Image atlas,
    Float32List transforms,
    Float32List rects,
    Int32List? colors, {
    required int filterRuns,
    required Float64List sigmas,
  }) {
    // Reuse the warmed shader for the last few glyphs instead of issuing
    // a separate filter pass for each remaining strength.
    final useShader =
        filterRuns >= _MotionPackedTextBlur.minimumFilters ||
        (_MotionShaderTextBlur.prepared != null && _hasFewBlurredGlyphs(sigmas));
    if (useShader && _paintShaderBlur(canvas, atlas, transforms, rects, colors, sigmas)) {
      return;
    }
    final packer = filterRuns >= _MotionPackedTextBlur.minimumFilters
        ? _packedBlur ??= _MotionPackedTextBlur(sigmas.length)
        : null;
    final packed = packer?.prepare(atlas, sigmas, transforms, rects, colors);
    try {
      var start = 0;
      while (start < sigmas.length) {
        var end = start + 1;
        if (packed != null && packer!.includes(start)) {
          while (end < sigmas.length && packer.includes(end)) {
            end++;
          }
          packer.paint(canvas, packed, _atlasPaint, startGlyph: start, endGlyph: end, usesOpacity: colors != null);
        } else {
          final sigma = sigmas[start];
          while (end < sigmas.length && sigmas[end] == sigma && (packed == null || !packer!.includes(end))) {
            end++;
          }
          final sigmaInPixels = sigma * _devicePixelRatio;
          if (sigma > 0 &&
              sigmaInPixels <= _MotionSparseTextBlur.maximumSigmaInPixels &&
              end == start + 1 &&
              _canUseShaderBlur &&
              _sparseBlur.paint(
                canvas,
                atlas,
                transforms,
                rects,
                colors,
                _atlasPaint,
                glyph: start,
                sigmaInPixels: sigmaInPixels,
                devicePixelRatio: _devicePixelRatio,
              )) {
            start = end;
            continue;
          }
          _paintGlyphAtlasRange(canvas, atlas, transforms, rects, colors, start: start, end: end, sigma: sigma);
        }
        start = end;
      }
    } finally {
      packed?.dispose();
    }
  }

  bool _hasFewBlurredGlyphs(Float64List sigmas) {
    var count = 0;
    for (final sigma in sigmas) {
      if (sigma > 0 && ++count >= _MotionPackedTextBlur.minimumFilters) return false;
    }
    return true;
  }

  bool get _canUseShaderBlur => !_shaderBlurUnavailable && _shaderSafe;

  bool _paintShaderBlur(
    Canvas canvas,
    ui.Image atlas,
    Float32List transforms,
    Float32List rects,
    Int32List? colors,
    Float64List sigmas,
  ) {
    if (!_canUseShaderBlur) return false;

    final prepared = _MotionShaderTextBlur.prepared;
    if (prepared == null) {
      _MotionShaderTextBlur.requestWarmUp(devicePixelRatio: _devicePixelRatio);
      return false;
    }

    final _MotionShaderTextBlur shader;
    try {
      shader = _shaderBlur ??= _MotionShaderTextBlur(
        prepared.program,
        atlas,
        useMesh: prepared.useMesh,
        paddingPixels: _paddingPixels,
      );
    } on Exception {
      _shaderBlurUnavailable = true;
      return false;
    }
    if (!shader.available) {
      shader.dispose();
      _shaderBlur = null;
      _shaderBlurUnavailable = true;
      return false;
    }

    if (!shader.prepare(transforms, rects, sigmas)) return false;

    var glyph = 0;
    var equalRunEnd = 0;
    while (glyph < sigmas.length) {
      final sigma = sigmas[glyph];
      if (sigma > 0 && glyph >= equalRunEnd) {
        equalRunEnd = glyph + 1;
        while (equalRunEnd < sigmas.length && sigmas[equalRunEnd] == sigma) {
          equalRunEnd++;
        }
        if (equalRunEnd - glyph >= _minimumEqualBlurGlyphs &&
            _isCompactBlurRun(transforms, rects, start: glyph, end: equalRunEnd, sigma: sigma)) {
          shader.flush(canvas);
          _EffectBlur.drawAtlasRange(
            canvas,
            atlas,
            transforms,
            rects,
            colors,
            _filteredAtlasPaint..imageFilter = blur.filter(sigma),
            start: glyph,
            end: equalRunEnd,
          );
          glyph = equalRunEnd;
          continue;
        }
      }
      final level = shader.sampleLevel(glyph);
      if (level >= 0) {
        final alpha = colors == null ? 255 : (colors[glyph] >> 24) & 255;
        if (shader.paint(canvas, transforms, rects, glyph, sigma, alpha / 255, level: level)) {
          usedShader = true;
          glyph++;
          continue;
        }
      }

      var end = glyph + 1;
      while (end < sigmas.length && sigmas[end] == sigma && (!shader.available || shader.sampleLevel(end) < 0)) {
        end++;
      }
      shader.flush(canvas);
      _paintGlyphAtlasRange(canvas, atlas, transforms, rects, colors, start: glyph, end: end, sigma: sigma);
      glyph = end;
    }
    shader.flush(canvas);
    return true;
  }

  static bool _isCompactBlurRun(
    Float32List transforms,
    Float32List rects, {
    required int start,
    required int end,
    required double sigma,
  }) {
    var left = double.infinity;
    var top = double.infinity;
    var right = double.negativeInfinity;
    var bottom = double.negativeInfinity;
    var spriteArea = 0.0;
    final halo = 2 * _EffectBlur.outset(sigma);
    for (var index = start * 4; index < end * 4; index += 4) {
      final scale = transforms[index];
      if (scale <= 0 || transforms[index + 1] != 0) return false;
      final x = transforms[index + 2];
      final y = transforms[index + 3];
      final width = (rects[index + 2] - rects[index]) * scale;
      final height = (rects[index + 3] - rects[index + 1]) * scale;
      left = math.min(left, x);
      top = math.min(top, y);
      right = math.max(right, x + width);
      bottom = math.max(bottom, y + height);
      spriteArea += (width + halo) * (height + halo);
    }

    // A shared layer is wasteful when glyphs are scattered across the canvas.
    return (right - left + halo) * (bottom - top + halo) <= spriteArea;
  }
}
