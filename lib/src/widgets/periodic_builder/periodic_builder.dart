import 'dart:async';
import 'dart:collection';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';

part 'periodic_group.dart';
part 'periodic_registry.dart';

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

class _PeriodicBuilderState extends State<PeriodicBuilder> {
  _PeriodicRegistry? _registry;
  _PeriodicGroup? _group;
  Timer? _timer;

  void _subscribe() {
    assert(widget.interval > Duration.zero, 'interval must be positive.');
    if (widget.interval <= Duration.zero) return;
    _registry = _PeriodicRegistry.current()..add(this);
  }

  void _refresh() => setState(() {});

  void _scheduleIndependent() {
    _timer = Timer(_PeriodicRegistry.delay(widget.interval.inMicroseconds), _tick);
  }

  void _tick() {
    _refresh();
    _scheduleIndependent();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = TickerMode.valuesOf(context).enabled;
    if (enabled == (_registry != null)) return;
    if (enabled) {
      _subscribe();
      return;
    }
    _registry!.remove(this);
    _registry = null;
  }

  @override
  void didUpdateWidget(PeriodicBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_registry == null || (widget.interval == oldWidget.interval && widget.anchor == oldWidget.anchor)) return;
    _registry!.remove(this);
    _registry = null;
    _subscribe();
  }

  @override
  void dispose() {
    _registry?.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
