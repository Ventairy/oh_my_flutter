import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_io.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_linux.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_windows.dart';
import 'package:oh_my_flutter/src/device/device_specs/pigeon_device_specs.dart';

void main() {
  test('when running on a supported OS, it should use the matching reader', () {
    expect(DeviceSpecsBackend.create(), switch (Platform.operatingSystem) {
      'windows' => isA<WindowsDeviceSpecs>(),
      'linux' => isA<LinuxDeviceSpecs>(),
      _ => isA<PigeonDeviceSpecs>(),
    });
  });
}
