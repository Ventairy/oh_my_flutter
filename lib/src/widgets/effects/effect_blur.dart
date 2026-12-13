part of '../motion/motion.dart';

/// Reuses the most recent Gaussian filter and its paint across frames.
final class _EffectBlur {
  // Rows driven by the same animation often ask for the same filter. Keep
  // the cache bounded even when unrelated effects visit unique values.
  static const _cacheSize = 128;
  static final _cachedSigmas = Float64List(_cacheSize);
  static final _cachedFilters = List<ui.ImageFilter?>.filled(_cacheSize, null);

  double _sigma = 0;
  ui.ImageFilter? _filter;
  late final _paint = Paint();

  void save(Canvas canvas, Rect bounds, double sigma, {required double opacity}) {
    _paint
      ..imageFilter = filter(sigma)
      ..color = Color.fromRGBO(255, 255, 255, opacity);
    canvas.saveLayer(bounds.inflate(outset(sigma)), _paint);
  }

  static void drawAtlasRange(
    Canvas canvas,
    ui.Image image,
    Float32List transforms,
    Float32List rects,
    Int32List? colors,
    Paint paint, {
    required int start,
    required int end,
  }) {
    canvas.drawRawAtlas(
      image,
      Float32List.sublistView(transforms, start * 4, end * 4),
      Float32List.sublistView(rects, start * 4, end * 4),
      colors == null ? null : Int32List.sublistView(colors, start, end),
      colors == null ? null : BlendMode.srcIn,
      null,
      paint,
    );
  }

  // Independent Gaussian blurs add variance. Normalize before squaring to
  // avoid overflow for large finite sigmas.
  static double combine(double first, double second) {
    if (first == 0) return second;
    if (second == 0) return first;
    final largest = math.max(first, second);
    final ratio = math.min(first, second) / largest;
    return largest * math.sqrt(1 + ratio * ratio);
  }

  // Gaussian contributions beyond three standard deviations are negligible.
  // Round out to preserve the edge of the engine's filter footprint.
  static double outset(double sigma) => (3 * sigma).ceilToDouble();

  ui.ImageFilter filter(double sigma) {
    if (_sigma == sigma && _filter != null) return _filter!;
    _sigma = sigma;
    final index = sigma.hashCode & (_cacheSize - 1);
    final cached = _cachedFilters[index];
    if (cached != null && _cachedSigmas[index] == sigma) return _filter = cached;
    final filter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal);
    _cachedSigmas[index] = sigma;
    _cachedFilters[index] = filter;
    return _filter = filter;
  }
}
