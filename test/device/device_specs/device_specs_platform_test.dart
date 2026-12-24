import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_platform.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_unsupported.dart';

void main() {
  test('when the platform reader changes, it should use the replacement on the next read', () async {
    final previous = DeviceSpecsPlatform.instance;
    addTearDown(() => DeviceSpecsPlatform.instance = previous);
    const specs = DeviceSpecs();
    DeviceSpecsPlatform.instance = DeviceSpecsBackend.create();
    expect(await specs.processorCount, isNull);
  });
}
