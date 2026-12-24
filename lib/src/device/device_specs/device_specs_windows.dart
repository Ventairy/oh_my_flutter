import 'dart:io';

import '../../gen/device_specs/device_specs.g.dart';
import 'device_specs_platform.dart';

/// Reads Windows memory through the host and processor count through Dart.
final class WindowsDeviceSpecs extends DeviceSpecsPlatform {
  @override
  Future<int?> get physicalMemoryBytes => DeviceSpecsHostApi().getPhysicalMemoryBytes();

  @override
  Future<int?> get processorCount async => Platform.numberOfProcessors;
}
