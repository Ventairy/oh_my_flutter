part of '../../motion.dart';

final class _ContinuousMotionTimeline extends ChangeNotifier with _MotionScheduleEntry {
  new(this._effect);

  ContinuousMotionEffect _effect;
  _ContinuousMotionCommand _command = .stop;
  Timer? _delay;
  int? _lastFrame;
  double _weight = 0;
  int _elapsed = 0;
  double _weightedElapsed = 0;
  double _rotationOffset = 0;

  @override
  bool get _hasRunningAnimation => _delay == null && (_command.activates || _weight > 0);

  ContinuousMotionProgress get progress => ContinuousMotionProgress(
    elapsed: Duration(microseconds: _elapsed),
    weightedElapsed: Duration(microseconds: _weightedElapsed.round()),
    weight: _weight,
  );

  void apply(EffectTransform transform) {
    transform._reset();
    if (_rotationOffset != 0) transform.rotate(_rotationOffset);
    _effect.apply(progress, transform);
    assert(!transform._hasDisintegration, 'Particle disintegration requires a timed effect.');
  }

  void updateEffect(ContinuousMotionEffect effect) {
    if (_effect == effect) return;
    if (_effect case final _ContinuousRotate previous when effect is _ContinuousRotate) {
      final time = progress.weightedElapsed;
      _rotationOffset += previous.degreesAt(time) - effect.degreesAt(time);
    }
    final reschedule = _delay != null && _effect.delay != effect.delay;
    _effect = effect;
    if (reschedule) {
      _cancelDelay();
      _scheduleStart();
      return;
    }
    if (_delay == null) _advance(0);
    updateScheduling();
  }

  @override
  set muted(bool value) {
    if (muted == value) return;
    _lastFrame = value ? null : _MotionScheduler.currentFrameMicroseconds;
    super.muted = value;
  }

  void command(_ContinuousMotionCommand command) {
    final wasRunning = _hasRunningAnimation;
    _command = command;
    if (!_command.activates) {
      _cancelDelay();
      if (command.stopsImmediately) _weight = 0;
    } else if (!wasRunning) {
      if (_delay != null) return;
      if (_effect is _ContinuousShake || _effect is _PeriodicEffect) {
        _elapsed = 0;
        _weightedElapsed = 0;
      }
      _scheduleStart();
      return;
    }
    _advance(0);
    updateScheduling();
    notifyListeners();
  }

  void _scheduleStart() {
    if (_effect.delay == Duration.zero) {
      _start();
      return;
    }
    _delay = Timer(_effect.delay, _start);
  }

  void _start() {
    _delay = null;
    _lastFrame = _MotionScheduler.currentFrameMicroseconds;
    _advance(0);
    updateScheduling();
    if (_weight > 0) notifyListeners();
  }

  void _cancelDelay() {
    _delay?.cancel();
    _delay = null;
  }

  @override
  void _advanceFrame(Duration timeStamp) {
    final now = timeStamp.inMicroseconds;
    final delta = now - (_lastFrame ?? now);
    _lastFrame = now;
    if (delta <= 0) return;
    _advance(delta);
    notifyListeners();
  }

  // Split at the nearest clock microsecond so floating-point residue cannot
  // extend a stage by a frame. Keep the area under each slope fractional.
  void _advance(int delta) {
    var remaining = delta;
    if (_command.activates) {
      final attack = _effect.attack.inMicroseconds;
      final rise = ((1 - _weight) * attack).round();
      if (remaining < rise) {
        _integrate(remaining, _weight + remaining / attack);
        return;
      }
      _integrate(rise, 1);
      remaining -= rise;
      if (_command.isSustained) {
        _integrate(remaining, 1);
        return;
      }
      _command = .stop;
    }
    final release = _effect.release.inMicroseconds;
    final fall = (_weight * release).round();
    if (remaining >= fall) {
      _integrate(fall, 0);
      return;
    }
    _integrate(remaining, _weight - remaining / release);
  }

  void _integrate(int microseconds, double nextWeight) {
    _elapsed += microseconds;
    _weightedElapsed += microseconds * (_weight + nextWeight) / 2;
    _weight = nextWeight;
  }

  @override
  void dispose() {
    _cancelDelay();
    _unschedule();
    super.dispose();
  }
}
