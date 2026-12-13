part of '../../motion.dart';

/// One image of the distinct visible glyphs, packed left to right in rows.
/// Oversized paragraphs can still be painted directly by their text painters.
final class _GlyphAtlas {
  const new _(this.image, this.sprites, this.paddingPixels);

  final ui.Image image;
  final List<_TextMotionSprite> sprites;
  final int paddingPixels;

  static const _maximumAtlasDimension = 2048;
  static const int _maximumAtlasPixels = 1024 * 1024;

  static _GlyphAtlas? build({
    required List<TextPainter> painters,
    required int glyphCount,
    required TextStyle style,
    required double pixelRatio,
    required ValueChanged<int> onTooLarge,
  }) {
    final paddingPixels = (_padding(style, pixelRatio) * pixelRatio).ceil();
    final sprites = <_TextMotionSprite>[];
    var x = 0;
    var y = 0;
    var rowHeight = 0;
    var atlasWidth = 0;
    for (var index = 0; index < glyphCount; index++) {
      final painter = painters[index];
      final glyphWidth = (painter.width * pixelRatio).ceil();
      final glyphHeight = (painter.height * pixelRatio).ceil();
      final spriteWidth = math.max(1, glyphWidth + paddingPixels * 2);
      final spriteHeight = math.max(1, glyphHeight + paddingPixels * 2);
      if (spriteWidth > _maximumAtlasDimension || spriteHeight > _maximumAtlasDimension) {
        onTooLarge(index + 1);
        return null;
      }
      if (x > 0 && x + spriteWidth > _maximumAtlasDimension) {
        x = 0;
        y += rowHeight;
        rowHeight = 0;
      }
      if (y + spriteHeight > _maximumAtlasDimension) {
        onTooLarge(index + 1);
        return null;
      }
      sprites.add((
        left: x.toDouble(),
        top: y.toDouble(),
        right: (x + spriteWidth).toDouble(),
        bottom: (y + spriteHeight).toDouble(),
        anchorX: paddingPixels + painter.width * pixelRatio / 2,
        anchorY: paddingPixels + painter.height * pixelRatio / 2,
      ));
      x += spriteWidth;
      rowHeight = math.max(rowHeight, spriteHeight);
      atlasWidth = math.max(atlasWidth, x);
    }
    final atlasHeight = y + rowHeight;
    if (atlasWidth * atlasHeight > _maximumAtlasPixels) {
      onTooLarge(glyphCount);
      return null;
    }

    final image = _rasterize(
      painters: painters,
      sprites: sprites,
      atlasWidth: atlasWidth,
      atlasHeight: atlasHeight,
      paddingPixels: paddingPixels,
      pixelRatio: pixelRatio,
    );
    return _GlyphAtlas._(image, sprites, paddingPixels);
  }

  static ui.Image _rasterize({
    required List<TextPainter> painters,
    required List<_TextMotionSprite> sprites,
    required int atlasWidth,
    required int atlasHeight,
    required int paddingPixels,
    required double pixelRatio,
  }) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixelRatio, pixelRatio);
    for (var index = 0; index < sprites.length; index += 1) {
      final sprite = sprites[index];
      final left = sprite.left / pixelRatio;
      final top = sprite.top / pixelRatio;
      final right = sprite.right / pixelRatio;
      final bottom = sprite.bottom / pixelRatio;
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(left, top, right, bottom));
      painters[index].paint(
        canvas,
        Offset(
          left + paddingPixels / pixelRatio,
          top + paddingPixels / pixelRatio,
        ),
      );
      canvas.restore();
    }
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(atlasWidth, atlasHeight);
    } finally {
      picture.dispose();
    }
  }

  static double _padding(TextStyle style, double pixelRatio) {
    var padding = math.max(2 / pixelRatio, (style.fontSize ?? kDefaultFontSize) * 0.2);
    final shadows = style.shadows;
    if (shadows == null) {
      return padding;
    }
    for (final shadow in shadows) {
      padding = math.max(
        padding,
        shadow.blurRadius * 2 + math.max(shadow.offset.dx.abs(), shadow.offset.dy.abs()),
      );
    }
    return padding;
  }
}
