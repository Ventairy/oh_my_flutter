part of '../../motion.dart';

/// Owns one effect's delay, clock and callbacks for its lifetime in a Motion.
final class _MotionTrack {
  new(this.effect, _MotionAnimationGroup group, this._onComplete)
    : animation = _MotionAnimation(group, effect.duration, effect.curve, effect.playback) {
    animation.addStatusListener(_onStatus);
  }

  MotionEffect effect;
  final _MotionAnimation animation;
  final VoidCallback _onComplete;
  Timer? _delay;
  _MotionTrackStatus _status = .waiting;

  bool get completed => _status == .completed;
  _MotionApplication get application => (animation: animation, effect: effect);

  /// Returns true when a change of playback mode requires a new run.
  bool update(MotionEffect next) {
    final previous = effect;
    effect = next;
    animation
      ..duration = next.duration
      ..curve = next.curve
      ..playback = next.playback;
    if (previous.playback != next.playback) {
      reset();
      return true;
    }
    if (_delay != null && previous.delay != next.delay) schedule();
    return false;
  }

  void reset() {
    _cancelDelay();
    _status = .waiting;
    animation.stopAt(0);
  }

  void hold(double value) {
    _cancelDelay();
    animation.stopAt(value);
  }

  void schedule() {
    reset();
    if (effect.delay == Duration.zero) {
      _start();
    } else {
      _delay = Timer(effect.delay, _start);
    }
  }

  void _start() {
    _delay = null;
    if (_status == .waiting) _status = .startPending;
    animation.start();
    sendPendingStart();
  }

  void sendPendingStart() {
    if (_status != .startPending || !animation.canNotifyStart) return;
    _status = .started;
    _dispatch(effect.onStart);
  }

  void reduceMotion() {
    if (!effect.playback.isOnce) {
      hold(0);
      return;
    }
    if (_status == .waiting) {
      _status = .started;
      _dispatch(effect.onStart);
    }
    hold(1);
  }

  void resume() {
    if (_status == .waiting) {
      schedule();
    } else if (!effect.playback.isOnce) {
      _start();
    }
  }

  void _onStatus(AnimationStatus status) {
    // A skipped startup also rests at 1, but has no playback callbacks.
    if (!status.isCompleted || !effect.playback.isOnce) return;
    if (_status != .started && _status != .startPending) return;
    _status = .completed;
    _dispatch(effect.onEnd);
    _onComplete();
  }

  void _dispatch(VoidCallback? callback) {
    if (callback == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_status != .disposed) callback();
    });
  }

  void _cancelDelay() {
    _delay?.cancel();
    _delay = null;
  }

  void dispose() {
    _status = .disposed;
    _cancelDelay();
    animation.dispose();
  }
}
