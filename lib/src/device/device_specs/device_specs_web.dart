import 'dart:js_interop';

import 'package:meta/meta.dart';

import 'device_specs_platform.dart';

part 'device_specs_navigator.dart';

/// Reads the logical processor count exposed by the browser.
final class DeviceSpecsBackend extends DeviceSpecsPlatform {
  /// Uses the current browser's hardware concurrency.
  new create();

  @override
  Future<int?> get processorCount async => parseConcurrency(_Navigator.hardwareConcurrency);

  /// Rejects invalid readings from embedded browsers.
  @visibleForTesting
  static int? parseConcurrency(JSAny? count) {
    if (count == null || !count.isA<JSNumber>()) return null;
    final value = (count as JSNumber).toDartDouble;
    if (!value.isFinite || value <= 0 || value != value.truncate()) return null;
    return value.toInt();
  }
}
