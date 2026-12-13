part of '../../motion.dart';

/// Callback lifecycle of an effect, independent of its current visual progress.
enum _MotionTrackStatus {
  waiting,
  startPending,
  started,
  completed,
  disposed,
}
