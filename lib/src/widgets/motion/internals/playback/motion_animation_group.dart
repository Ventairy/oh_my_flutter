part of '../../motion.dart';

/// Owns the animation channels for one [Motion] scheduler entry.
class _MotionAnimationGroup {
  static final _MotionScheduler _scheduler = _MotionScheduler.instance;

  final tracks = <_MotionTrack>[];
  bool _muted = false;
  bool _forceFrames = false;
  bool _disposed = false;

  _MotionAnimationGroup? _schedulerPrevious;
  _MotionAnimationGroup? _schedulerNext;
  bool _schedulerLinked = false;

  bool get forceFrames => _forceFrames;
  set forceFrames(bool value) {
    if (_forceFrames == value) {
      return;
    }
    final oldValue = _forceFrames;
    _forceFrames = value;
    if (_schedulerLinked) {
      _scheduler.updateForceFrames(oldValue: oldValue, newValue: value);
    }
  }

  bool get muted => _muted;
  set muted(bool value) {
    if (_muted == value) {
      return;
    }
    _muted = value;
    updateScheduling();
  }

  void updateScheduling() {
    if (_disposed || _muted || !_hasRunningAnimation) {
      _scheduler.remove(this);
      return;
    }
    _scheduler.add(this);
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _scheduler.remove(this);
    for (final track in tracks) {
      track.dispose();
    }
    tracks.clear();
  }

  void _tick(Duration timeStamp) {
    if (_disposed || _muted) {
      return;
    }
    for (var index = 0; index < tracks.length; index += 1) {
      tracks[index].animation._tick(timeStamp);
    }
    updateScheduling();
  }

  bool get _hasRunningAnimation {
    for (var index = 0; index < tracks.length; index += 1) {
      if (tracks[index].animation._isRunning) {
        return true;
      }
    }
    return false;
  }
}
