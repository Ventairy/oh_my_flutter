import 'dart:async';

import 'package:flutter/widgets.dart';

/// Prevents duplicate submissions or overlapping requests while an action runs.
///
/// Each builder accepts the first invocation and ignores further calls until
/// the action finishes. You choose how to display progress.
///
/// See the [AsyncLeadBuilder guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/async_lead_builder.md).
class AsyncLeadBuilder extends StatefulWidget {
  /// Creates a builder that allows one action to run at a time.
  const new({required this.action, required this.builder, super.key});

  /// The action to invoke when the consumer calls `run`.
  ///
  /// Supply null to disable execution. Replacing this callback affects the
  /// next invocation and lets any pending action finish.
  final FutureOr<void> Function()? action;

  /// Builds the UI with an execution callback and the current running state.
  ///
  /// `run` is null while [action] is null or running. Otherwise, it returns
  /// a future that completes with the action, including any error it produces.
  /// Repeated calls through a saved callback complete immediately while busy.
  ///
  /// `isRunning` indicates whether an asynchronous action is pending.
  /// Synchronous actions do not trigger a rebuild.
  final Widget Function(BuildContext context, Future<void> Function()? run, bool isRunning) builder;

  @override
  State<AsyncLeadBuilder> createState() => _AsyncLeadBuilderState();
}

class _AsyncLeadBuilderState extends State<AsyncLeadBuilder> {
  bool _isRunning = false;

  Future<void> _run() async {
    if (!mounted || _isRunning) return;

    final action = widget.action;
    if (action == null) return;

    // Guard against reentrant calls before we know whether the action is async.
    _isRunning = true;
    var asynchronous = false;
    try {
      final result = action();
      if (result is! Future<void>) return;

      asynchronous = true;
      if (mounted) setState(() {});
      await result;
    } finally {
      _isRunning = false;
      if (mounted && asynchronous) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, widget.action == null || _isRunning ? null : _run, _isRunning);
  }
}
