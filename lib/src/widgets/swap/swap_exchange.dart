part of 'swap.dart';

/// One clock per replacement. Older exits keep their clock until they finish.
final class _SwapExchange {
  new({
    required TickerProvider vsync,
    required SwapEffect effect,
    required Widget previous,
    required _SwapLayer? interrupted,
    required this._onFinish,
  }) : _clock = AnimationController(vsync: vsync, duration: effect.duration) {
    final progress = _clock.drive(CurveTween(curve: effect.curve));
    final particles = interrupted?.freezeParticles();
    final exit = _SwapLayer(
      application: _SwapApplication.outgoing(
        effect,
        particles == null ? interrupted?.application : null,
        interrupted?.progress.value ?? 0,
      ),
      progress: progress,
      prepare: _waitForCapture,
    );
    entrance = _SwapLayer(
      application: _SwapApplication.incoming(effect),
      progress: progress,
      prepare: _waitForCapture,
      entering: true,
    );
    outgoing = _SwapLayer.excludeInteraction(
      key: ObjectKey(this),
      child: exit.wrap(particles ?? previous),
    );
  }

  final AnimationController _clock;
  final ValueChanged<_SwapExchange> _onFinish;
  late final _SwapLayer entrance;
  late final Widget outgoing;
  int _pending = 0;
  bool _disposed = false;

  void start() {
    _clock.addStatusListener((status) {
      if (status.isCompleted) _onFinish(this);
    });
    if (_pending == 0) _clock.forward();
  }

  /// A failed capture settles the exchange. A canceled entrance releases
  /// only its own wait so the outgoing child can still finish.
  ValueChanged<bool> _waitForCapture() {
    _pending++;
    var released = false;
    return (ready) {
      if (released || _disposed) return;
      released = true;
      _pending--;
      if (!ready) {
        _onFinish(this);
      } else if (_pending == 0) {
        _clock.forward();
      }
    };
  }

  void dispose() {
    _disposed = true;
    _clock.dispose();
  }
}
