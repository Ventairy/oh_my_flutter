part of '../../motion.dart';

class _RenderMotionParticleBlur extends RenderProxyBox {
  new(this._applications, {required this.preview}) {
    _updateBlur();
  }

  List<_MotionApplication> _applications;
  final bool preview;
  final _transform = EffectTransform._();
  final _blur = _EffectBlur();
  double _sigma = 0;

  List<_MotionApplication> get applications => _applications;
  set applications(List<_MotionApplication> value) {
    if (listEquals(_applications, value)) return;
    if (attached) _unlisten();
    _applications = value;
    if (attached) _listen();
    _updateBlur();
  }

  @override
  bool get isRepaintBoundary => child != null && _sigma > 0;

  @override
  OffsetLayer updateCompositedLayer({required covariant ImageFilterLayer? oldLayer}) {
    return (oldLayer ?? ImageFilterLayer())..imageFilter = _blur.filter(_sigma);
  }

  @override
  Rect get paintBounds => (Offset.zero & size).inflate(_EffectBlur.outset(_sigma));

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _listen();
    _updateBlur();
  }

  @override
  void detach() {
    _unlisten();
    super.detach();
  }

  void _listen() {
    for (final application in _applications) {
      application.animation.addListener(_updateBlur);
    }
  }

  void _unlisten() {
    for (final application in _applications) {
      application.animation.removeListener(_updateBlur);
    }
  }

  void _updateBlur() {
    _transform._apply(_applications);
    if (preview) _transform._finishOperations();
    final sigma = preview ? _transform._previewBlurSigma : _transform._blurSigma;
    if (_sigma == sigma) return;
    final wasRepaintBoundary = isRepaintBoundary;
    _sigma = sigma;
    if (wasRepaintBoundary != isRepaintBoundary) {
      markNeedsCompositingBitsUpdate();
      markNeedsPaint();
    } else if (isRepaintBoundary) {
      markNeedsCompositedLayerUpdate();
    }
  }
}
