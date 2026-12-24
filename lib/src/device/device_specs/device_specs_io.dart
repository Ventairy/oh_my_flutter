import 'dart:io';

import 'device_specs_linux.dart';
import 'device_specs_platform.dart';
import 'device_specs_unsupported.dart' as unsupported;
import 'device_specs_windows.dart';
import 'pigeon_device_specs.dart';

/// Selects a reader for the current operating system.
abstract final class DeviceSpecsBackend {
  /// Creates a native reader only on systems with a registered host.
  static DeviceSpecsPlatform create() {
    if (Platform.isLinux) return LinuxDeviceSpecs();
    if (Platform.isWindows) return WindowsDeviceSpecs();
    if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
      return PigeonDeviceSpecs();
    }
    return unsupported.DeviceSpecsBackend.create();
  }
}
