part of 'periodic_builder.dart';

class _PeriodicRegistry with WidgetsBindingObserver {
  new _(this.zone);

  factory current() {
    final zone = Zone.current;
    return _registries.putIfAbsent(zone, () {
      final registry = _PeriodicRegistry._(zone);
      WidgetsBinding.instance.addObserver(registry);
      return registry;
    });
  }

  // Keep clocks and timer callbacks in the zone that owns the widgets.
  static final _registries = <Zone, _PeriodicRegistry>{};

  final Zone zone;
  final independent = <_PeriodicBuilderState>{};
  final groups = <(int, int), _PeriodicGroup>{};

  // Equal deadlines and intervals imply equal phases, hence the same group.
  final deadlines = SplayTreeSet<_PeriodicGroup>((a, b) {
    final order = a.deadline.compareTo(b.deadline);
    return order == 0 ? a.interval.compareTo(b.interval) : order;
  });

  Timer? _timer;
  bool _pending = false;
  bool paused = (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) != AppLifecycleState.resumed;

  static Duration delay(int micros) {
    const microsPerMs = Duration.microsecondsPerMillisecond;
    if (micros <= 0) return const Duration(milliseconds: 1);
    return Duration(milliseconds: (micros + microsPerMs - 1) ~/ microsPerMs);
  }

  void add(_PeriodicBuilderState member) {
    final anchor = member.widget.anchor;
    if (anchor == null) {
      independent.add(member);
      if (!paused) member._scheduleIndependent();
      return;
    }
    final interval = member.widget.interval.inMicroseconds;

    // Anchors a whole number of intervals apart always fire together.
    final phase = anchor.microsecondsSinceEpoch % interval;
    final group = groups.putIfAbsent((interval, phase), () => _PeriodicGroup(interval, phase));
    member._group = group;
    group.members.add(member);
    if (group.members.length > 1 || paused) return;
    group.align(clock.now().microsecondsSinceEpoch);
    deadlines.add(group);
    if (!_pending && deadlines.first == group) _reschedule();
  }

  void remove(_PeriodicBuilderState member) {
    final group = member._group;
    if (group == null) {
      independent.remove(member);
      member._timer?.cancel();
      member._timer = null;
    } else {
      member._group = null;
      group.members.remove(member);
      if (group.members.isNotEmpty) return;
      groups.remove((group.interval, group.phase));
      if (!paused) {
        final first = !_pending && deadlines.first == group;
        deadlines.remove(group);
        if (first) _reschedule();
      }
    }
    if (independent.isNotEmpty || groups.isNotEmpty) return;
    WidgetsBinding.instance.removeObserver(this);
    _registries.remove(zone);
  }

  void _reschedule() {
    _timer?.cancel();
    if (deadlines.isEmpty) return;
    _pending = true;
    // A single build can insert many progressively earlier deadlines.
    zone.scheduleMicrotask(_arm);
  }

  void _arm() {
    _pending = false;
    if (paused || deadlines.isEmpty) return;
    _timer = Timer(delay(deadlines.first.deadline - clock.now().microsecondsSinceEpoch), _tick);
  }

  // Sample once so late callbacks skip missed intervals and never run a group twice.
  void _tick() {
    final now = clock.now().microsecondsSinceEpoch;
    while (deadlines.first.deadline <= now) {
      final group = deadlines.first;
      deadlines.remove(group);
      group.refresh(now);
      deadlines.add(group);
    }
    _arm();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final wasPaused = paused;
    paused = state != AppLifecycleState.resumed;
    if (wasPaused == paused) return;
    if (paused) {
      _timer?.cancel();
      deadlines.clear();
      for (final member in independent) {
        member._timer?.cancel();
      }
      return;
    }
    zone.run(_resume);
  }

  void _resume() {
    for (final member in independent) {
      member._tick();
    }
    if (groups.isEmpty) return;
    final now = clock.now().microsecondsSinceEpoch;
    for (final group in groups.values) {
      group.refresh(now);
      deadlines.add(group);
    }
    if (!_pending) _arm();
  }
}
