import 'device_specs_unsupported.dart'
    if (dart.library.io) 'device_specs_io.dart'
    if (dart.library.js_interop) 'device_specs_web.dart'
    as backend;

/// Supplies the readings supported by the current platform.
abstract class DeviceSpecsPlatform {
  /// Selects the platform reader. Tests may substitute a controlled reader.
  static DeviceSpecsPlatform instance = backend.DeviceSpecsBackend.create();

  /// Returns the system model.
  Future<String?> get model async => null;

  /// Returns total physical memory in bytes.
  Future<int?> get physicalMemoryBytes async => null;

  /// Returns the logical processor count.
  Future<int?> get processorCount async => null;

  /// Returns the highest CPU frequency limit in MHz.
  Future<int?> get maxCpuFrequencyMHz async => null;
}
