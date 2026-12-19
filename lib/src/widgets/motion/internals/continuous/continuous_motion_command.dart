part of '../../motion.dart';

enum _ContinuousMotionCommand {
  start,
  attack,
  stop,
  reset;

  bool get activates => isSustained || this == attack;
  bool get isSustained => this == start;
  bool get stopsImmediately => this == reset;
}
