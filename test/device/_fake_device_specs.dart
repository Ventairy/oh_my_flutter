part of 'device_test.dart';

class _FakeDeviceSpecs implements DeviceSpecs {
  const new();

  @override
  Future<String?> get model async => 'example';

  @override
  Future<int?> get processorCount async => 4;

  @override
  Future<int?> get maxCpuFrequencyMHz async => 1800;

  @override
  Future<int?> get physicalMemoryBytes async => 4294967296;
}
