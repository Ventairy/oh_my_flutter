part of '../../motion.dart';

mixin _MotionScheduleEntry {
  static final _MotionScheduler _scheduler = _MotionScheduler.instance;

  bool _muted = false;
  bool _forceFrames = false;
  bool _disposed = false;

  _MotionScheduleEntry? _schedulerPrevious;
  _MotionScheduleEntry? _schedulerNext;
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

  bool get _hasRunningAnimation;

  void _advanceFrame(Duration timeStamp);

  void _tick(Duration timeStamp) {
    if (_disposed || _muted) return;
    _advanceFrame(timeStamp);
    updateScheduling();
  }

  void _unschedule() {
    _disposed = true;
    _scheduler.remove(this);
  }
}
