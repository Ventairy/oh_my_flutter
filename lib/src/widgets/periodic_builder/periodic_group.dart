part of 'periodic_builder.dart';

class _PeriodicGroup {
  new(this.interval, this.phase);

  final int interval;
  final int phase;
  final members = <_PeriodicBuilderState>{};
  late int deadline;

  void align(int now) {
    deadline = now + interval - (now - phase) % interval;
  }

  void refresh(int now) {
    for (final member in members) {
      member._refresh();
    }
    align(now);
  }
}
