@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_web.dart';

void main() {
  test('when Chrome exposes concurrency, it should report the browser value', () async {
    final navigator = globalContext.getProperty<JSObject>('navigator'.toJS);
    expect(
      await DeviceSpecsBackend.create().processorCount,
      navigator.getProperty<JSNumber>('hardwareConcurrency'.toJS).toDartInt,
    );
  });

  test('when reading other specifications, it should leave them unavailable', () async {
    final specs = DeviceSpecsBackend.create();
    expect(await (specs.model, specs.physicalMemoryBytes, specs.maxCpuFrequencyMHz).wait, (null, null, null));
  });

  test('when concurrency is missing, it should return null', () {
    expect(DeviceSpecsBackend.parseConcurrency(null), isNull);
  });

  for (final value in [0, -1, 1.5, double.infinity, '4']) {
    test('when concurrency is $value, it should return null', () {
      expect(DeviceSpecsBackend.parseConcurrency(value.jsify()), isNull);
    });
  }
}
