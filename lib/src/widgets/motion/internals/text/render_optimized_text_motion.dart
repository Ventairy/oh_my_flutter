part of '../../motion.dart';

/// Paints animated graphemes from a shared glyph atlas.
class _RenderOptimizedTextMotion extends RenderBox with RelayoutWhenSystemFontsChangeMixin {
  new(_OptimizedTextMotion configuration)
    : _graphemes = configuration.graphemes,
      _applications = configuration.applications,
      _previewScale = configuration.previewScale,
      _layout = configuration.layout,
      _attributedLabel = configuration.attributedLabel,
      _semanticsIdentifier = configuration.semanticsIdentifier,
      _timelines = configuration.applications.map(_GlyphTimeline.new).toList(growable: false);

  final _atlasPainter = _GlyphAtlasPainter();
  Float64List? _glyphSigmas;
  final Paint _fallbackOpacityPaint = Paint();
  final Paint _overflowLayerPaint = Paint();
  final Paint _overflowShaderPaint = Paint()..blendMode = BlendMode.modulate;
  final EffectTransform _effectTransform = EffectTransform._();
  late final VoidCallback _animationListener = markNeedsPaint;
  late final AnimationStatusListener _atlasStatusListener = _prepareAtlasOnPlayback;

  List<String> _graphemes;
  List<_TextMotionApplication> _applications;
  double? _previewScale;
  List<_GlyphTimeline> _timelines;
  _TextMotionLayout _layout;
  AttributedString _attributedLabel;
  String? _semanticsIdentifier;

  TextPainter? _textPainter;
  List<TextPainter> _glyphPainters = const <TextPainter>[];
  List<ui.TextBox> _placeholderBoxes = const <ui.TextBox>[];
  List<int> _spriteIndexByCharacter = const <int>[];
  _GlyphAtlas? _atlas;
  Float32List? _atlasRects;
  Float32List? _atlasTransforms;
  Int32List? _atlasColors;
  Float64List? _characterCenters;
  Float64List? _spriteAnchors;
  bool _atlasDisabled = false;
  int? _firstOversizedAtlasGlyphCount;
  bool _atlasDeferred = false;
  bool _needsClipping = false;
  bool _paintsParagraph = false;
  ui.Shader? _overflowShader;
  double _computedBlurSigma = 0;
  Rect _cachedPaintBounds = Rect.zero;

  @override
  bool get isRepaintBoundary => true;

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  Rect get paintBounds => _cachedPaintBounds;

  void _updatePaintBounds() {
    if (_needsClipping) {
      _cachedPaintBounds = Offset.zero & size;
      return;
    }

    if (_timelines.every((effect) => effect.bounds.maximumRotationDegrees == 0)) {
      _cachedPaintBounds = _EffectGeometry.paintBoundsFor(size, _timelines.map((effect) => effect.bounds));
      return;
    }

    var bounds = Offset.zero & size;
    final paintCount = math.min(_placeholderBoxes.length, _spriteIndexByCharacter.length);
    for (var index = 0; index < paintCount; index += 1) {
      final box = _placeholderBoxes[index];
      final characterBounds = _EffectGeometry.paintBoundsFor(
        Size(box.right - box.left, box.bottom - box.top),
        _timelines.map((effect) => effect.bounds),
      ).shift(Offset(box.left, box.top));
      bounds = bounds.expandToInclude(characterBounds);
    }
    _cachedPaintBounds = bounds;
  }

  void updateConfiguration(_OptimizedTextMotion next) {
    final semanticsChanged =
        _attributedLabel != next.attributedLabel ||
        _semanticsIdentifier != next.semanticsIdentifier ||
        _layout.textDirection != next.layout.textDirection;
    if (_layout != next.layout || !listEquals(_graphemes, next.graphemes)) {
      _graphemes = next.graphemes;
      _layout = next.layout;
      _clearTextResources();
      markNeedsLayout();
    }
    if (_previewScale != next.previewScale) {
      _previewScale = next.previewScale;
      markNeedsPaint();
    }
    if (!listEquals(_applications, next.applications)) {
      _replaceApplications(next.applications);
    }
    if (semanticsChanged) {
      _attributedLabel = next.attributedLabel;
      _semanticsIdentifier = next.semanticsIdentifier;
      markNeedsSemanticsUpdate();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _attachAnimations();
  }

  @override
  void detach() {
    _detachAnimations();
    super.detach();
  }

  @override
  void systemFontsDidChange() {
    super.systemFontsDidChange();
    _clearTextResources();
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    final painter = _prepareText();
    return (painter..layout()).minIntrinsicWidth;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    final painter = _prepareText();
    return (painter..layout()).maxIntrinsicWidth;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    return _intrinsicHeight(width);
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    return _intrinsicHeight(width);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final painter = _prepareText();
    _layoutPainter(painter, constraints);
    return constraints.constrain(painter.size);
  }

  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) {
    final painter = _prepareText();
    _layoutPainter(painter, constraints);
    return painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  }

  @override
  double computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final painter = _prepareText();
    _layoutPainter(painter, constraints);
    return painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  }

  @override
  void performLayout() {
    final painter = _prepareText();
    _layoutPainter(painter, constraints);
    final textSize = painter.size;
    size = constraints.constrain(textSize);
    _placeholderBoxes = painter.inlinePlaceholderBoxes ?? const <ui.TextBox>[];
    if (!_atlasDeferred) _buildAtlas();
    _preparePaintBuffers();
    _configureOverflow(textSize, painter.didExceedMaxLines);
    _updatePaintBounds();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _paintContent(context.canvas, offset);
  }

  void _paintContent(Canvas canvas, Offset offset, {bool applyBlur = true}) {
    final painter = _textPainter;
    if (painter == null) return;
    if (_atlasDeferred) {
      if (applyBlur && !_paintsParagraph && _isHiddenWhileWaiting) return;
      _prepareDeferredAtlas();
    }
    if (_needsClipping) {
      final bounds = offset & size;
      if (_overflowShader == null) {
        canvas.save();
      } else {
        canvas.saveLayer(bounds, _overflowLayerPaint);
      }
      canvas.clipRect(bounds);
    }

    if (_paintsParagraph) {
      painter.paint(canvas, offset);
    }
    final atlas = _atlas;
    if (atlas == null) {
      _paintGlyphsWithoutAtlas(canvas, offset, applyBlur: applyBlur);
    } else {
      _paintAtlas(canvas, atlas.image, offset, applyBlur: applyBlur);
    }

    if (_needsClipping) {
      final shader = _overflowShader;
      if (shader != null) {
        _overflowShaderPaint.shader = shader;
        canvas
          ..translate(offset.dx, offset.dy)
          ..drawRect(Offset.zero & size, _overflowShaderPaint);
      }
      canvas.restore();
    }
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..attributedLabel = _attributedLabel
      ..textDirection = _layout.textDirection;
    final semanticsIdentifier = _semanticsIdentifier;
    if (semanticsIdentifier != null) {
      config.identifier = semanticsIdentifier;
    }
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    _prepareMotionFrame();
    final states = List.generate(
      _spriteIndexByCharacter.length,
      (index) {
        _computeMotionState();
        return (
          opacity: _effectTransform._opacity,
          scale: _effectTransform._scale,
          rotation: _effectTransform._rotationDegrees,
          translationX: _effectTransform._translationX,
          translationY: _effectTransform._translationY,
        );
      },
      growable: false,
    );
    properties
      ..add(IntProperty('animatedCharacterCount', states.length))
      ..add(
        FlagProperty(
          'glyphBlurProgram',
          value: _MotionShaderTextBlur.prepared != null,
          ifTrue: 'glyph blur shader warmed',
        ),
      )
      ..add(FlagProperty('glyphBlurShader', value: _atlasPainter.usedShader, ifTrue: 'glyph blur shader was used'))
      ..add(IterableProperty<String>('graphemes', _graphemes))
      ..add(
        IterableProperty<String>(
          'effects',
          _timelines.map(
            (effect) => effect.effect.runtimeType.toString(),
          ),
        ),
      )
      ..add(
        IterableProperty<double>(
          'characterOpacities',
          states.map((state) => state.opacity),
        ),
      )
      ..add(
        IterableProperty<double>(
          'characterScales',
          states.map((state) => state.scale),
        ),
      )
      ..add(
        IterableProperty<double>(
          'characterRotations',
          states.map((state) => state.rotation),
        ),
      )
      ..add(
        IterableProperty<Offset>(
          'characterTranslations',
          states.map(
            (state) => Offset(state.translationX, state.translationY),
          ),
        ),
      )
      ..add(DiagnosticsProperty<TextStyle>('style', _layout.style))
      ..add(DiagnosticsProperty<StrutStyle>('strutStyle', _layout.strutStyle))
      ..add(EnumProperty<TextAlign>('textAlign', _layout.textAlign))
      ..add(EnumProperty<TextDirection>('textDirection', _layout.textDirection))
      ..add(DiagnosticsProperty<Locale>('locale', _layout.locale))
      ..add(FlagProperty('softWrap', value: _layout.softWrap, ifTrue: 'enabled'))
      ..add(EnumProperty<TextOverflow>('overflow', _layout.overflow))
      ..add(DiagnosticsProperty<TextScaler>('textScaler', _layout.textScaler))
      ..add(IntProperty('maxLines', _layout.maxLines))
      ..add(EnumProperty<TextWidthBasis>('textWidthBasis', _layout.textWidthBasis))
      ..add(
        DiagnosticsProperty<ui.TextHeightBehavior>(
          'textHeightBehavior',
          _layout.textHeightBehavior,
        ),
      )
      ..add(EnumProperty<ui.Hyphens>('hyphens', _layout.hyphens))
      ..add(EnumProperty<TextBaseline>('baseline', _layout.baseline))
      ..add(
        FlagProperty(
          'paintsParagraph',
          value: _paintsParagraph,
          ifTrue: 'yes',
        ),
      )
      ..add(FlagProperty('usesAtlas', value: _atlas != null, ifTrue: 'yes'));
  }

  @override
  void dispose() {
    _clearTextResources();
    super.dispose();
  }

  double _intrinsicHeight(double width) {
    final painter = _prepareText();
    return (painter..layout(minWidth: width, maxWidth: _adjustMaxWidth(width))).height;
  }

  double _adjustMaxWidth(double maxWidth) {
    return _layout.softWrap || _layout.overflow == TextOverflow.ellipsis ? maxWidth : double.infinity;
  }

  void _layoutPainter(TextPainter painter, BoxConstraints constraints) {
    painter.layout(
      minWidth: constraints.minWidth,
      maxWidth: _adjustMaxWidth(constraints.maxWidth),
    );
  }

  TextPainter _prepareText() {
    final cachedPainter = _textPainter;
    if (cachedPainter != null) {
      return cachedPainter;
    }

    final spans = <InlineSpan>[];
    final dimensions = <PlaceholderDimensions>[];
    final glyphPainters = <TextPainter>[];
    final uniqueGlyphs = <String, int>{};
    final spriteIndexByCharacter = <int>[];
    for (final grapheme in _graphemes) {
      if (!_TextMotionTransition.isVisible(grapheme)) {
        spans.add(TextSpan(text: grapheme));
        continue;
      }

      var spriteIndex = uniqueGlyphs[grapheme];
      if (spriteIndex == null) {
        spriteIndex = glyphPainters.length;
        uniqueGlyphs[grapheme] = spriteIndex;
        glyphPainters.add(_createGlyphPainter(grapheme)..layout());
      }
      final glyphPainter = glyphPainters[spriteIndex];
      spriteIndexByCharacter.add(spriteIndex);
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: _layout.baseline,
          child: const SizedBox.shrink(),
        ),
      );
      dimensions.add(
        PlaceholderDimensions(
          size: glyphPainter.size,
          alignment: PlaceholderAlignment.baseline,
          baseline: _layout.baseline,
          baselineOffset: glyphPainter.computeDistanceToActualBaseline(
            _layout.baseline,
          ),
        ),
      );
    }

    final painter = TextPainter(
      text: TextSpan(
        style: _layout.style,
        locale: _layout.locale,
        children: spans,
      ),
      textAlign: _layout.textAlign,
      textDirection: _layout.textDirection,
      textScaler: _layout.textScaler,
      maxLines: _layout.maxLines,
      ellipsis: _layout.overflow == TextOverflow.ellipsis ? '\u2026' : null,
      locale: _layout.locale,
      strutStyle: _layout.strutStyle,
      textWidthBasis: _layout.textWidthBasis,
      textHeightBehavior: _layout.textHeightBehavior,
      hyphens: _layout.hyphens,
    )..setPlaceholderDimensions(dimensions);
    _textPainter = painter;
    _glyphPainters = glyphPainters;
    _spriteIndexByCharacter = spriteIndexByCharacter;
    if (_isHiddenWhileWaiting) {
      _setAtlasDeferred(true);
    }
    return painter;
  }

  bool get _isHiddenWhileWaiting {
    // A disintegration preview may still need a sharp source for capture.
    if (_previewScale != null ||
        !_timelines.any((effect) => effect.bounds.maximumBlurSigma > 0) ||
        _timelines.any((effect) => !effect.animation.status.isDismissed)) {
      return false;
    }
    _prepareMotionFrame();
    _computeMotionState();
    return _effectTransform._opacity <= 0 && _computedBlurSigma > 0;
  }

  void _setAtlasDeferred(bool deferred) {
    if (_atlasDeferred == deferred) return;
    _atlasDeferred = deferred;
    if (!attached) return;
    for (final effect in _timelines) {
      if (deferred) {
        effect.animation.addStatusListener(_atlasStatusListener);
      } else {
        effect.animation.removeStatusListener(_atlasStatusListener);
      }
    }
  }

  void _prepareAtlasOnPlayback(AnimationStatus status) {
    if (status.isAnimating) _prepareDeferredAtlas();
  }

  void _prepareDeferredAtlas() {
    if (!_atlasDeferred) return;
    _setAtlasDeferred(false);
    _buildAtlas();
    _preparePaintBuffers();
  }

  TextPainter _createGlyphPainter(String grapheme) {
    return TextPainter(
      text: TextSpan(text: grapheme, style: _layout.style, locale: _layout.locale),
      textDirection: _layout.textDirection,
      textScaler: _layout.textScaler,
      maxLines: 1,
      locale: _layout.locale,
      strutStyle: _layout.strutStyle,
      textWidthBasis: TextWidthBasis.longestLine,
      textHeightBehavior: _layout.textHeightBehavior,
      hyphens: _layout.hyphens,
    );
  }

  void _buildAtlas() {
    final cachedCount = _atlas?.sprites.length ?? 0;
    if (_atlasDisabled || cachedCount == _glyphPainters.length) return;

    final paintCount = math.min(_placeholderBoxes.length, _spriteIndexByCharacter.length);
    var glyphCount = _glyphPainters.length;
    if (paintCount < _spriteIndexByCharacter.length) {
      // Sprite indices follow first appearance. The visible text needs
      // only the prefix through the highest index it references.
      glyphCount = 0;
      for (var index = 0; index < paintCount; index++) {
        glyphCount = math.max(glyphCount, _spriteIndexByCharacter[index] + 1);
      }
    }
    if (glyphCount <= cachedCount) return;
    final oversizedCount = _firstOversizedAtlasGlyphCount;
    if (oversizedCount != null && glyphCount >= oversizedCount) {
      _discardAtlas();
      return;
    }

    final atlas = _GlyphAtlas.build(
      painters: _glyphPainters,
      glyphCount: glyphCount,
      style: _layout.style,
      pixelRatio: _layout.devicePixelRatio,
      onTooLarge: (count) => _firstOversizedAtlasGlyphCount = count,
    );
    _discardAtlas();
    _atlas = atlas;
    if (atlas != null) _atlasPainter.configure(atlas, _layout.style, _layout.devicePixelRatio);
  }

  void _discardAtlas() {
    _atlasPainter.releaseAtlas();
    _atlas?.image.dispose();
    _atlas = null;
  }

  void _preparePaintBuffers() {
    final paintCount = math.min(
      _placeholderBoxes.length,
      _spriteIndexByCharacter.length,
    );
    final centerBufferLength = paintCount * 2;
    if (_characterCenters?.length != centerBufferLength) {
      _characterCenters = Float64List(centerBufferLength);
      _spriteAnchors = Float64List(centerBufferLength);
    }
    final centers = _characterCenters!;
    final anchors = _spriteAnchors!;
    for (var index = 0; index < paintCount; index += 1) {
      final box = _placeholderBoxes[index];
      final centerIndex = index * 2;
      centers[centerIndex] = (box.left + box.right) / 2;
      centers[centerIndex + 1] = (box.top + box.bottom) / 2;
      if (_atlas != null) {
        final sprite = _atlas!.sprites[_spriteIndexByCharacter[index]];
        anchors[centerIndex] = sprite.anchorX;
        anchors[centerIndex + 1] = sprite.anchorY;
      }
    }
    if (_atlas == null) {
      _atlasRects = null;
      _atlasTransforms = null;
      _atlasColors = null;
      return;
    }
    final bufferLength = paintCount * 4;
    if (_atlasRects?.length != bufferLength) {
      _atlasRects = Float32List(bufferLength);
      _atlasTransforms = Float32List(bufferLength);
    }
    if (_atlasColors?.length != paintCount) {
      _atlasColors = Int32List(paintCount);
      _glyphSigmas = null;
      _atlasPainter.resetPacking();
    }
    final rects = _atlasRects!;
    for (var index = 0; index < paintCount; index += 1) {
      final sprite = _atlas!.sprites[_spriteIndexByCharacter[index]];
      final bufferIndex = index * 4;
      rects[bufferIndex] = sprite.left;
      rects[bufferIndex + 1] = sprite.top;
      rects[bufferIndex + 2] = sprite.right;
      rects[bufferIndex + 3] = sprite.bottom;
    }
  }

  void _paintAtlas(Canvas canvas, ui.Image atlas, Offset offset, {required bool applyBlur}) {
    final rects = _atlasRects;
    final transforms = _atlasTransforms;
    if (rects == null || transforms == null || rects.isEmpty) {
      return;
    }
    final colors = _atlasColors!;
    final centers = _characterCenters!;
    final anchors = _spriteAnchors!;
    final paintCount = centers.length ~/ 2;
    final inverseDevicePixelRatio = 1 / _layout.devicePixelRatio;
    final offsetX = offset.dx;
    final offsetY = offset.dy;
    var usesOpacity = false;
    var filterRuns = 0;
    var previousSigma = 0.0;
    _prepareMotionFrame();
    for (var index = 0; index < paintCount; index += 1) {
      _computeMotionState();
      final bufferIndex = index * 4;
      final centerIndex = index * 2;
      final rasterScale = _effectTransform._scale * inverseDevicePixelRatio;
      final scaledCosine = rasterScale * _effectTransform._cosine;
      final scaledSine = rasterScale * _effectTransform._sine;
      transforms[bufferIndex] = scaledCosine;
      transforms[bufferIndex + 1] = scaledSine;
      transforms[bufferIndex + 2] =
          offsetX +
          centers[centerIndex] +
          _effectTransform._translationX -
          scaledCosine * anchors[centerIndex] +
          scaledSine * anchors[centerIndex + 1];
      transforms[bufferIndex + 3] =
          offsetY +
          centers[centerIndex + 1] +
          _effectTransform._translationY -
          scaledSine * anchors[centerIndex] -
          scaledCosine * anchors[centerIndex + 1];
      final alpha = _effectTransform._opacity >= 1 ? 255 : (_effectTransform._opacity.clamp(0.0, 1.0) * 255).round();
      colors[index] = alpha << 24;
      usesOpacity = usesOpacity || alpha < 255;
      final sigma = applyBlur && alpha > 0 && rasterScale != 0 ? _computedBlurSigma : 0.0;
      if (sigma > 0) {
        _glyphSigmas ??= Float64List(paintCount);
        if (sigma != previousSigma) filterRuns++;
      }
      previousSigma = sigma;
      _glyphSigmas?[index] = sigma;
    }

    final atlasColors = usesOpacity ? colors : null;
    try {
      _atlasPainter.paint(canvas, atlas, transforms, rects, atlasColors, filterRuns: filterRuns, sigmas: _glyphSigmas);
    } on ui.PictureRasterizationException {
      _discardAtlas();
      _atlasDisabled = true;
      _paintGlyphsWithoutAtlas(canvas, offset, applyBlur: applyBlur);
    }
  }

  void _paintGlyphsWithoutAtlas(Canvas canvas, Offset offset, {required bool applyBlur}) {
    final centers = _characterCenters;
    if (centers == null) {
      return;
    }
    final paintCount = centers.length ~/ 2;
    final offsetX = offset.dx;
    final offsetY = offset.dy;
    _prepareMotionFrame();
    for (var index = 0; index < paintCount; index += 1) {
      _computeMotionState();
      if (_effectTransform._opacity <= 0 || _effectTransform._scale == 0 || !_effectTransform._scale.isFinite) {
        continue;
      }
      final centerIndex = index * 2;
      final painter = _glyphPainters[_spriteIndexByCharacter[index]];
      final x = offsetX + centers[centerIndex] + _effectTransform._translationX;
      final y = offsetY + centers[centerIndex + 1] + _effectTransform._translationY;
      final sigma = applyBlur ? _computedBlurSigma : 0.0;
      final opacity = _effectTransform._opacity.clamp(0.0, 1.0);
      if (sigma > 0) {
        final scale = _effectTransform._scale.abs();
        final cosine = _effectTransform._cosine.abs();
        final sine = _effectTransform._sine.abs();
        _atlasPainter.blur.save(
          canvas,
          Rect.fromCenter(
            center: Offset(x, y),
            width: scale * (cosine * painter.width + sine * painter.height),
            height: scale * (sine * painter.width + cosine * painter.height),
          ),
          sigma,
          opacity: opacity,
        );
      }
      canvas
        ..save()
        ..translate(x, y);
      if (_effectTransform._sine != 0 || _effectTransform._cosine != 1) {
        canvas.rotate(math.atan2(_effectTransform._sine, _effectTransform._cosine));
      }
      canvas
        ..scale(_effectTransform._scale, _effectTransform._scale)
        ..translate(-painter.width / 2, -painter.height / 2);
      final needsOpacityLayer = sigma == 0 && opacity < 1;
      if (needsOpacityLayer) {
        _fallbackOpacityPaint.color = Color.fromRGBO(255, 255, 255, opacity);
        canvas.saveLayer(Offset.zero & painter.size, _fallbackOpacityPaint);
      }
      painter.paint(canvas, Offset.zero);
      if (needsOpacityLayer) canvas.restore();
      canvas.restore();
      if (sigma > 0) canvas.restore();
    }
  }

  void _computeMotionState() {
    _effectTransform._reset();
    for (var effectIndex = 0; effectIndex < _timelines.length; effectIndex += 1) {
      _timelines[effectIndex].applyNext(_effectTransform);
    }
    final previewScale = _previewScale;
    if (previewScale == null) {
      _computedBlurSigma = _effectTransform._blurSigma;
    } else {
      _effectTransform._finishOperations();
      _computedBlurSigma = previewScale > 0 ? _effectTransform._previewBlurSigma / previewScale : 0;
      _effectTransform._resetTransform();
    }
  }

  void _prepareMotionFrame() {
    for (var index = 0; index < _timelines.length; index += 1) {
      _timelines[index].prepareFrame();
    }
  }

  void _configureOverflow(Size textSize, bool didExceedMaxLines) {
    _overflowShader = null;
    _paintsParagraph =
        (_layout.hyphens == ui.Hyphens.manual && _graphemes.contains('\u00AD')) ||
        _layout.style.background != null ||
        _layout.style.backgroundColor != null ||
        (_layout.style.decoration != null && _layout.style.decoration != TextDecoration.none) ||
        (_layout.overflow == TextOverflow.ellipsis && didExceedMaxLines);
    final didOverflowHeight = size.height < textSize.height || didExceedMaxLines;
    final didOverflowWidth = size.width < textSize.width;
    if (!didOverflowHeight && !didOverflowWidth) {
      _needsClipping = false;
      return;
    }
    if (_layout.overflow == TextOverflow.visible) {
      _needsClipping = false;
      return;
    }
    _needsClipping = true;
    if (_layout.overflow != TextOverflow.fade) {
      return;
    }

    final fadePainter = TextPainter(
      text: TextSpan(style: _layout.style, text: '\u2026'),
      textDirection: _layout.textDirection,
      textScaler: _layout.textScaler,
      locale: _layout.locale,
    )..layout();
    if (didOverflowWidth) {
      final (fadeStart, fadeEnd) = switch (_layout.textDirection) {
        TextDirection.rtl => (fadePainter.width, 0.0),
        TextDirection.ltr => (size.width - fadePainter.width, size.width),
      };
      _overflowShader = ui.Gradient.linear(
        Offset(fadeStart, 0),
        Offset(fadeEnd, 0),
        const <Color>[Color(0xFFFFFFFF), Color(0x00FFFFFF)],
      );
    } else {
      final fadeEnd = size.height;
      final fadeStart = fadeEnd - fadePainter.height / 2;
      _overflowShader = ui.Gradient.linear(
        Offset(0, fadeStart),
        Offset(0, fadeEnd),
        const <Color>[Color(0xFFFFFFFF), Color(0x00FFFFFF)],
      );
    }
    fadePainter.dispose();
  }

  void _replaceApplications(List<_TextMotionApplication> applications) {
    if (attached) {
      _detachAnimations();
    }
    _applications = applications;
    _timelines = applications.map(_GlyphTimeline.new).toList(growable: false);
    if (hasSize) {
      _updatePaintBounds();
    }
    if (attached) {
      _attachAnimations();
    }
    markNeedsPaint();
  }

  void _attachAnimations() {
    for (final effect in _timelines) {
      effect.animation.addListener(_animationListener);
      if (_atlasDeferred) effect.animation.addStatusListener(_atlasStatusListener);
    }
  }

  void _detachAnimations() {
    for (final effect in _timelines) {
      effect.animation.removeListener(_animationListener);
      if (_atlasDeferred) effect.animation.removeStatusListener(_atlasStatusListener);
    }
  }

  void _clearTextResources() {
    _setAtlasDeferred(false);
    _discardAtlas();
    _textPainter?.dispose();
    _textPainter = null;
    for (final painter in _glyphPainters) {
      painter.dispose();
    }
    _glyphPainters = const <TextPainter>[];
    _placeholderBoxes = const <ui.TextBox>[];
    _spriteIndexByCharacter = const <int>[];
    _atlasRects = null;
    _atlasTransforms = null;
    _atlasColors = null;
    _glyphSigmas = null;
    _atlasPainter.resetPacking();
    _characterCenters = null;
    _spriteAnchors = null;
    _atlasDisabled = false;
    _firstOversizedAtlasGlyphCount = null;
    _paintsParagraph = false;
    _overflowShader = null;
  }
}
