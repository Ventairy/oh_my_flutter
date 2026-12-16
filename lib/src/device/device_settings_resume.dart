import 'dart:async';

import 'package:flutter/widgets.dart';

/// Coordinates the single pending return from the app's system settings.
final class DeviceSettingsResume {
  new _(this._onResume) {
    _listener = AppLifecycleListener(
      onResume: () {
        _resumed = true;
        _deliverIfReady();
      },
      onInactive: () => _resumed = false,
      onDetach: _cancel,
    );
  }

  static DeviceSettingsResume? _pending;

  final VoidCallback _onResume;
  late final AppLifecycleListener _listener;
  bool _opened = false;
  bool _resumed = false;

  /// Starts listening before launch so a quick return cannot be missed.
  static Future<bool> open({
    required Future<bool> Function() launch,
    required VoidCallback? onResume,
  }) async {
    _pending?._cancel();
    if (onResume == null) return await launch();

    final request = DeviceSettingsResume._(onResume);
    _pending = request;
    try {
      request._opened = await launch();
    } finally {
      if (request._opened) {
        request._deliverIfReady();
      } else {
        request._cancel();
      }
    }
    return request._opened;
  }

  void _deliverIfReady() {
    if (!_opened || !_resumed || _pending != this) return;

    // Let callers handle the launch result before starting the next action.
    Timer.run(() {
      if (_pending != this || !_resumed) return;
      _cancel();
      _onResume();
    });
  }

  void _cancel() {
    if (_pending != this) return;
    _pending = null;
    _listener.dispose();
  }
}
