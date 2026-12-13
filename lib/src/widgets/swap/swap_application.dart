part of 'swap.dart';

/// Adapts one side of an exchange to the externally driven renderer.
final class _SwapApplication extends DrivenEffect {
  factory incoming(SwapEffect effect) => _entrances[effect] ??= _SwapApplication._incoming(effect);

  factory outgoing(SwapEffect effect, _SwapApplication? entrance, double at) {
    if (entrance != null) return _SwapApplication._outgoing(effect, entrance, at);
    return _exits[effect] ??= _SwapApplication._outgoing(effect, null, 0);
  }

  new _incoming(SwapEffect effect, {bool driven = false})
    : _apply = effect.applyIncoming,
      bounds = effect.incomingBounds,
      _entrance = null,
      _at = 0,
      super(
        duration: effect.duration,
        curve: driven ? Curves.linear : effect.curve,
        boundedByEndpoints: _boundedByEndpoints(effect),
        allowsBlurResampling: effect.runtimeType == BlurSwapEffect,
      );

  new _outgoing(
    SwapEffect effect,
    this._entrance,
    this._at, {
    bool driven = false,
  }) : _apply = effect.applyOutgoing,
       bounds = effect.outgoingBounds,
       super(
         duration: effect.duration,
         curve: driven ? Curves.linear : effect.curve,
         // The built-in never enlarges content. Its exit ends at full scale
         // and maximum blur, including any blur from a frozen entrance.
         boundedByEndpoints: _boundedByEndpoints(effect) && (_entrance?.boundedByEndpoints ?? true),
         allowsBlurResampling: effect.runtimeType == BlurSwapEffect && _entrance == null,
       );

  // Immutable effects can share their two programs across widgets. Only
  // interrupted exits depend on a particular exchange's progress.
  static final _entrances = Expando<_SwapApplication>();
  static final _exits = Expando<_SwapApplication>();

  static final _driven = Expando<({_SwapApplication incoming, _SwapApplication outgoing})>();

  static ({_SwapApplication incoming, _SwapApplication outgoing}) driven(
    SwapEffect effect,
  ) => _driven[effect] ??= (
    incoming: _SwapApplication._incoming(effect, driven: true),
    outgoing: _SwapApplication._outgoing(effect, null, 0, driven: true),
  );

  // Subclasses can add intermediate peaks, so only trust the exact built-ins.
  static bool _boundedByEndpoints(SwapEffect effect) =>
      effect.runtimeType == BlurSwapEffect || effect.runtimeType == ScaleBlurSwapEffect;

  final void Function(double, EffectTransform) _apply;
  final _SwapApplication? _entrance;
  final double _at;

  @override
  final EffectBounds? bounds;

  @override
  void apply(double progress, EffectTransform transform) {
    // Freeze only the interrupted entrance. The new exit has its own clock.
    _entrance?.apply(_at, transform);
    _apply(progress, transform);
  }
}
