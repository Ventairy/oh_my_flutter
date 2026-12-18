part of 'morph.dart';

// A set of elements that must keep painting together until all are ready.
final class _MorphFlightCohort {
  final _members = <_MorphActiveFlight>{};
  bool _releaseScheduled = false;

  bool get isReady => !_members.any((flight) => flight.blocksCohortCompletion);

  void add(_MorphActiveFlight flight) {
    _members.add(flight);
    flight.cohort = this;
  }

  void remove(_MorphActiveFlight flight) {
    _members.remove(flight);
    flight.cohort = null;
    if (isReady) scheduleRelease();
  }

  void scheduleRelease() {
    if (_releaseScheduled || !_members.any((flight) => flight.heldForCohort)) return;
    _releaseScheduled = true;
    scheduleMicrotask(_release);
  }

  void _release() {
    _releaseScheduled = false;
    if (!isReady) return;
    final held = _members.where((flight) => flight.heldForCohort).toList(growable: false);
    for (final flight in held) {
      flight.coordinator._releaseCohortFlight(flight);
    }
  }
}
