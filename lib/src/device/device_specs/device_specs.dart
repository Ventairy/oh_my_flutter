import 'device_specs_platform.dart';

/// Helps apps tailor their behavior to the device's hardware specifications.
///
/// Use this utility directly or through `Device.specs`. Each reading can be
/// unavailable independently. No permissions are requested.
///
/// See the [device specs guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/device_specs.md)
/// for platform coverage and examples.
interface class DeviceSpecs {
  /// Creates a utility for reading specifications on demand.
  const new();

  /// Reads the system's model name or identifier, or null if unavailable.
  ///
  /// Apple devices report a machine identifier. Linux preserves the firmware
  /// product name, including placeholder text. This is not a serial number.
  Future<String?> get model async {
    try {
      final value = await DeviceSpecsPlatform.instance.model;
      return value == '' ? null : value;
    } on Object {
      return null;
    }
  }

  /// Reads total physical memory visible to the OS in bytes, or null if unavailable.
  ///
  /// This value does not describe free memory or the app's memory limit.
  Future<int?> get physicalMemoryBytes => _positive(() => DeviceSpecsPlatform.instance.physicalMemoryBytes);

  /// Reads the number of logical processors reported to the app.
  ///
  /// Browsers can report a lower count. Returns null if unavailable.
  Future<int?> get processorCount => _positive(() => DeviceSpecsPlatform.instance.processorCount);

  /// Reads the highest reported CPU frequency limit in whole MHz.
  ///
  /// Returns null if the platform cannot provide a reliable maximum across
  /// all cores or frequency policies. Actual operating speeds can be lower.
  Future<int?> get maxCpuFrequencyMHz => _positive(() => DeviceSpecsPlatform.instance.maxCpuFrequencyMHz);

  static Future<int?> _positive(Future<int?> Function() read) async {
    try {
      final value = await read();
      return value != null && value > 0 ? value : null;
    } on Object {
      return null;
    }
  }
}
