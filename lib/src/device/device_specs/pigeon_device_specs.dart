import '../../gen/device_specs/device_specs.g.dart';
import 'device_specs_platform.dart';

/// Reads individual specifications from the native host.
final class PigeonDeviceSpecs extends DeviceSpecsPlatform {
  final _api = DeviceSpecsHostApi();

  @override
  Future<String?> get model => _api.getModel();

  @override
  Future<int?> get physicalMemoryBytes => _api.getPhysicalMemoryBytes();

  @override
  Future<int?> get processorCount => _api.getProcessorCount();

  @override
  Future<int?> get maxCpuFrequencyMHz => _api.getMaxCpuFrequencyMHz();
}
