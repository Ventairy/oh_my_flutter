import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';

/// Rebuilds content at regular intervals, such as a clock or a relative date.
///
/// Updates pause while the app is in the background or [TickerMode] is
/// disabled. The content refreshes immediately when updates resume.
///
/// See the [PeriodicBuilder guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/periodic_builder.md).
class PeriodicBuilder extends StatefulWidget {
  /// Builds content immediately and then at each [interval].
  const new({
    required this.interval,
    required this.builder,
    this.anchor,
    super.key,
  });

  /// The positive duration between scheduled updates.
  final Duration interval;

  /// Builds the content to refresh. Read the current time here when needed.
  final WidgetBuilder builder;

  /// Aligns updates to multiples of [interval] relative to this instant.
  ///
  /// Without an anchor, the first update follows one full interval.
  final DateTime? anchor;

  @override
  State<PeriodicBuilder> createState() => _PeriodicBuilderState();
}

class _PeriodicBuilderState extends State<PeriodicBuilder> with WidgetsBindingObserver {
  Timer? _timer;
  bool _tickersEnabled = false;

  void _schedule() {
    _timer?.cancel();
    final interval = widget.interval.inMicroseconds;
    assert(interval > 0, 'interval must be positive.');
    if (!_tickersEnabled ||
        (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) != AppLifecycleState.resumed) {
      return;
    }

    final anchor = widget.anchor;
    final remaining = anchor == null ? interval : interval - clock.now().difference(anchor).inMicroseconds % interval;
    const microsPerMs = Duration.microsecondsPerMillisecond;
    final milliseconds = (remaining + microsPerMs - 1) ~/ microsPerMs;
    _timer = Timer(Duration(milliseconds: milliseconds), _refresh);
  }

  void _refresh() {
    setState(() {});
    _schedule();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = TickerMode.valuesOf(context).enabled;
    if (enabled == _tickersEnabled) return;
    _tickersEnabled = enabled;
    _schedule();
  }

  @override
  void didUpdateWidget(PeriodicBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.interval != oldWidget.interval || widget.anchor != oldWidget.anchor) _schedule();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _timer?.cancel();
      return;
    }
    if (_tickersEnabled) _refresh();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
