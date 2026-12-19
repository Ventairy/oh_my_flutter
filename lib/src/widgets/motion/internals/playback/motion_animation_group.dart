part of '../../motion.dart';

/// Owns the animation channels for one [Motion] scheduler entry.
class _MotionAnimationGroup with _MotionScheduleEntry {
  final tracks = <_MotionTrack>[];

  void dispose() {
    if (_disposed) {
      return;
    }
    _unschedule();
    for (final track in tracks) {
      track.dispose();
    }
    tracks.clear();
  }

  @override
  void _advanceFrame(Duration timeStamp) {
    for (var index = 0; index < tracks.length; index += 1) {
      tracks[index].animation._tick(timeStamp);
    }
  }

  @override
  bool get _hasRunningAnimation {
    for (var index = 0; index < tracks.length; index += 1) {
      if (tracks[index].animation._isRunning) {
        return true;
      }
    }
    return false;
  }
}
