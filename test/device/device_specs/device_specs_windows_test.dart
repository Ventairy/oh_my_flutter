import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_windows.dart';

void main() {
  test('when the Windows host is absent, it should still expose the local processor count', () async {
    final specs = WindowsDeviceSpecs();
    expect(await (specs.model, specs.processorCount, specs.maxCpuFrequencyMHz).wait, (
      null,
      Platform.numberOfProcessors,
      null,
    ));
  });
}
