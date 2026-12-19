part of '../motion/motion.dart';

/// Paints one widget through a composed list of motion effects.
class _RenderMotionTransition extends RenderProxyBox implements RestingPaintTransform {
  new({required List<_MotionApplication> applications, required _ContinuousApplication? continuous})
    : _applications = applications,
      _continuous = continuous,
      _bounds = _EffectGeometry.boundsFor(applications: applications, continuous: continuous) {
    _updateMotionState();
  }

  static final bool _usesSkia = !ui.ImageFilter.isShaderFilterSupported;

  final _blur = _EffectBlur();
  late final _resampledBlur = ResampledEffectBlur();
  BlurResamplingBudget? _blurBudget;
  bool? _resampleThisBlur;
  ui.ImageFilter? _fadeInput;
  ui.ImageFilter? _fadedFilter;
  int _fadeAlpha = 255;
  late ui.ColorFilter _fadeColor;
  final _imageFilterLayer = LayerHandle<ImageFilterLayer>();
  final _transformLayer = LayerHandle<TransformLayer>();
  final Matrix4 _paintTransform = Matrix4.identity();
  late final Matrix4 _firstLayerTransform = Matrix4.zero();
  late final Matrix4 _secondLayerTransform = Matrix4.zero();
  final EffectTransform _effectTransform = EffectTransform._();
  late final VoidCallback _animationListener = _updateMotionState;

  _ContinuousApplication? _continuous;
  List<_MotionApplication> _applications;

  void update({required List<_MotionApplication> applications, required _ContinuousApplication? continuous}) {
    if (_continuous == continuous && listEquals(_applications, applications)) {
      return;
    }
    if (attached) {
      _detachAnimations();
    }
    _applications = applications;
    _continuous = continuous;
    _fadedFilter = null;
    _bounds = _EffectGeometry.boundsFor(applications: applications, continuous: continuous);
    if (attached) {
      _attachAnimations();
    }
    _updateMotionState();
    if (hasSize) {
      _updatePaintBounds();
    }
  }

  List<EffectBounds> _bounds;
  double _opacity = 1;
  double _scale = 1;
  double _cosine = 1;
  double _sine = 0;
  double _translationX = 0;
  double _translationY = 0;
  Rect _cachedPaintBounds = Rect.zero;

  int _alpha = 255;

  bool get _paintsChild => child != null && _alpha != 0 && _scale != 0 && _scale.isFinite;

  bool get _usesOpacityLayer => _alpha > 0 && _alpha < 255;

  bool get _hasTransform {
    return _scale != 1 || _cosine != 1 || _sine != 0 || _translationX != 0 || _translationY != 0;
  }

  bool get _usesBlurLayer => _paintsChild && _effectTransform._blurSigma > 0;

  @override
  bool get isRepaintBoundary => _paintsChild && (_usesOpacityLayer || _usesBlurLayer);

  @override
  OpacityLayer updateCompositedLayer({
    required covariant OpacityLayer? oldLayer,
  }) {
    final layer = oldLayer ?? OpacityLayer();
    final transformLayer = _transformLayer.layer;
    if (_hasTransform && transformLayer != null && transformLayer.transform != _paintTransform) {
      // Leave the matrix the layer currently holds intact so assigning its
      // replacement invalidates the retained rendering.
      final next = identical(transformLayer.transform, _firstLayerTransform)
          ? _secondLayerTransform
          : _firstLayerTransform;
      transformLayer.transform = next..setFrom(_paintTransform);
    }
    if (!_usesBlurLayer) return layer..alpha = _alpha;

    final effect = _applications.singleOrNull?.effect;
    final gaussian = _blurFilter();
    final isDriven = effect is DrivenEffect;
    // A simple Skia recording can reuse its input with a composed filter.
    // Composited children and Impeller use the outer opacity path below.
    final composeFade =
        _usesOpacityLayer &&
        !kIsWeb &&
        defaultTargetPlatform == .android &&
        _usesSkia &&
        (!_hasTransform || isDriven) &&
        !child!.needsCompositing;
    (_imageFilterLayer.layer ??= ImageFilterLayer()).imageFilter = composeFade
        ? _withSkiaFade(gaussian, output: isDriven)
        : gaussian;

    // The engine can apply inherited opacity to the filtered output in the
    // same draw. Putting the fade inside the filter can need another pass.
    return layer..alpha = composeFade ? 255 : _alpha;
  }

  ui.ImageFilter _blurFilter() {
    final sigma = _effectTransform._blurSigma;
    final budget = _blurBudget;
    if (budget != null && (_resampleThisBlur ??= budget.canResample)) {
      final resampled = _resampledBlur.filterFor(this, sigma);
      if (resampled != null) return resampled;
    }
    return _blur.filter(sigma);
  }

  bool _updateBlurBudget() {
    final effect = _applications.singleOrNull?.effect;
    final isActive =
        Platform.isAndroid &&
        _usesSkia &&
        effect is DrivenEffect &&
        effect.allowsBlurResampling &&
        !_hasTransform &&
        _usesOpacityLayer &&
        _usesBlurLayer &&
        attached;
    if (isActive == (_blurBudget != null)) return false;

    if (isActive) {
      _blurBudget = BlurResamplingBudget.forPipeline(owner!)..add();
    } else {
      _releaseBlurBudget();
    }
    return true;
  }

  void _releaseBlurBudget() {
    _blurBudget?.remove();
    _blurBudget = null;
    _resampleThisBlur = null;
  }

  ui.ImageFilter _withSkiaFade(
    ui.ImageFilter gaussian, {
    required bool output,
  }) {
    final changedAlpha = _fadeAlpha != _alpha;
    if (changedAlpha) {
      _fadeAlpha = _alpha;
      _fadeColor = ui.ColorFilter.mode(Color.fromARGB(_alpha, 0, 0, 0), BlendMode.dstIn);
    }
    if (!identical(_fadeInput, gaussian) || changedAlpha || _fadedFilter == null) {
      _fadeInput = gaussian;
      _fadedFilter = output
          ? ui.ImageFilter.compose(outer: _fadeColor, inner: gaussian)
          : ui.ImageFilter.compose(outer: gaussian, inner: _fadeColor);
    }
    return _fadedFilter!;
  }

  @override
  Rect get paintBounds => _cachedPaintBounds;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _attachAnimations();
    _updateBlurBudget();
  }

  @override
  void detach() {
    _releaseBlurBudget();
    _detachAnimations();
    super.detach();
  }

  @override
  void dispose() {
    _imageFilterLayer.layer = null;
    _transformLayer.layer = null;
    super.dispose();
  }

  @override
  void performLayout() {
    super.performLayout();
    _updateBlurBudget();
    _updatePaintTransform();
    _updatePaintBounds();
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    return hitTestChildren(result, position: position);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (child == null || _scale == 0 || !_scale.isFinite) {
      return false;
    }
    if (!_hasTransform) {
      return super.hitTestChildren(result, position: position);
    }
    return result.addWithPaintTransform(
      transform: _paintTransform,
      position: position,
      hitTest: (result, position) {
        return super.hitTestChildren(result, position: position);
      },
    );
  }

  @override
  bool paintsChild(RenderObject child) {
    assert(identical(child, this.child), 'The child must be attached to this Motion.');
    return _paintsChild;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_usesBlurLayer) {
      context.pushLayer(
        _imageFilterLayer.layer!,
        _paintTransformedChild,
        offset,
        childPaintBounds: paintBounds,
      );
      return;
    }
    _imageFilterLayer.layer = null;
    if (!_paintsChild) {
      _transformLayer.layer = null;
      return;
    }
    _paintTransformedChild(context, offset);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_paintTransform);
  }

  @override
  void applyRestingPaintTransform(RenderObject child, Matrix4 transform) {
    assert(
      identical(child, this.child),
      'The child must be attached to this Motion.',
    );
    // The proxy's child has a zero layout offset. Its animation affects paint
    // without changing that stable layout frame.
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('opacity', _opacity))
      ..add(DoubleProperty('scale', _scale))
      ..add(
        DiagnosticsProperty<Offset>(
          'translation',
          Offset(_translationX, _translationY),
        ),
      )
      ..add(
        IterableProperty<String>(
          'effects',
          _applications.map((effect) => effect.effect.runtimeType.toString()),
        ),
      );
  }

  void _paintTransformedChild(PaintingContext context, Offset offset) {
    if (!_hasTransform) {
      _transformLayer.layer = null;
      super.paint(context, offset);
      return;
    }
    _transformLayer.layer = context.pushTransform(
      // Keep the transform outside the retained drawing so each animation
      // tick can update it alongside opacity and blur.
      isRepaintBoundary || child!.needsCompositing,
      offset,
      _paintTransform,
      super.paint,
      oldLayer: _transformLayer.layer,
    );
  }

  void _updateMotionState() {
    final wasRepaintBoundary = isRepaintBoundary;
    final usedBlurLayer = _usesBlurLayer;
    final paintedChild = _paintsChild;
    final hadTransform = _hasTransform;
    final previousAlpha = _alpha;
    final previousSigma = _effectTransform._blurSigma;
    if (_continuous case final movement?) {
      movement.timeline.apply(_effectTransform);
    } else {
      _effectTransform._apply(_applications);
    }
    final transformChanged =
        _scale != _effectTransform._scale ||
        _cosine != _effectTransform._cosine ||
        _sine != _effectTransform._sine ||
        _translationX != _effectTransform._translationX ||
        _translationY != _effectTransform._translationY;
    _opacity = _effectTransform._opacity;
    // Use the same precision as OpacityLayer for visibility and invalidation.
    _alpha = (_opacity.clamp(0.0, 1.0) * 255).round();
    _scale = _effectTransform._scale;
    _cosine = _effectTransform._cosine;
    _sine = _effectTransform._sine;
    _translationX = _effectTransform._translationX;
    _translationY = _effectTransform._translationY;

    final blurPathChanged = _updateBlurBudget();
    final boundaryChanged = wasRepaintBoundary != isRepaintBoundary;
    if (boundaryChanged) {
      markNeedsCompositingBitsUpdate();
    }
    if (transformChanged) {
      if (hasSize) _updatePaintTransform();
      if (owner?.semanticsOwner != null) {
        final parent = this.parent;
        // Flutter's ExcludeSemantics omits the entire subtree while active.
        final semanticsExcluded =
            parent is RenderExcludeSemantics && parent.runtimeType == RenderExcludeSemantics && parent.excluding;
        if (!semanticsExcluded) markNeedsSemanticsUpdate();
      }
    }

    if (boundaryChanged ||
        usedBlurLayer != _usesBlurLayer ||
        paintedChild != _paintsChild ||
        (_paintsChild && hadTransform != _hasTransform)) {
      markNeedsPaint();
    } else if (_paintsChild &&
        (blurPathChanged ||
            transformChanged ||
            previousAlpha != _alpha ||
            previousSigma != _effectTransform._blurSigma)) {
      if (isRepaintBoundary) {
        markNeedsCompositedLayerUpdate();
      } else {
        markNeedsPaint();
      }
    }
  }

  void _updatePaintTransform() {
    final storage = _paintTransform.storage;
    final scaledCosine = _scale * _cosine;
    final scaledSine = _scale * _sine;
    final halfWidth = size.width / 2;
    final halfHeight = size.height / 2;
    storage[0] = scaledCosine;
    storage[1] = scaledSine;
    storage[4] = -scaledSine;
    storage[5] = scaledCosine;
    storage[12] = _translationX + (1 - scaledCosine) * halfWidth + scaledSine * halfHeight;
    storage[13] = _translationY - scaledSine * halfWidth + (1 - scaledCosine) * halfHeight;
  }

  void _updatePaintBounds() {
    _cachedPaintBounds = _EffectGeometry.paintBoundsFor(size, _bounds);
  }

  void _attachAnimations() {
    _continuous?.timeline.addListener(_animationListener);
    for (final effect in _applications) {
      effect.animation.addListener(_animationListener);
    }
  }

  void _detachAnimations() {
    _continuous?.timeline.removeListener(_animationListener);
    for (final effect in _applications) {
      effect.animation.removeListener(_animationListener);
    }
  }
}
