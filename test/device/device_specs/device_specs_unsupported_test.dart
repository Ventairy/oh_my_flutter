import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_unsupported.dart';

void main() {
  test('when the platform has no hardware APIs, it should return null for every reading', () async {
    final reader = DeviceSpecsBackend.create();
    expect(await (reader.model, reader.processorCount, reader.physicalMemoryBytes, reader.maxCpuFrequencyMHz).wait, (
      null,
      null,
      null,
      null,
    ));
  });
}
