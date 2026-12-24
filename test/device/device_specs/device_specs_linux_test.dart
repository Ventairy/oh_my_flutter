@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_linux.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_platform.dart';

void main() {
  const specs = DeviceSpecs();
  final original = DeviceSpecsPlatform.instance;
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('device_specs');
    DeviceSpecsPlatform.instance = LinuxDeviceSpecs.test(root.path);
  });

  tearDown(() async {
    DeviceSpecsPlatform.instance = original;
    await root.delete(recursive: true);
  });

  Future<void> write(String path, String value) async {
    final file = File('${root.path}/$path');
    await file.create(recursive: true);
    await file.writeAsString(value);
  }

  for (final (input, expected) in [
    ('To Be Filled By O.E.M.\n', 'To Be Filled By O.E.M.'),
    ('  Notebook  ', '  Notebook  '),
    ('\n', null),
  ]) {
    test('when the product name is "${input.trim()}", it should remove only the final newline', () async {
      await write('sys/class/dmi/id/product_name', input);
      expect(await specs.model, expected);
    });
  }

  test('when kernel files are unavailable, it should still report the processor count', () async {
    expect(await (specs.model, specs.processorCount, specs.physicalMemoryBytes, specs.maxCpuFrequencyMHz).wait, (
      null,
      Platform.numberOfProcessors,
      null,
      null,
    ));
  });

  test('when memory exceeds four GiB, it should convert MemTotal to bytes', () async {
    await write('proc/meminfo', 'MemTotal:       8388608 kB\nMemFree: 42 kB\n');
    expect(await specs.physicalMemoryBytes, 8589934592);
  });

  test('when MemTotal is malformed, it should leave memory unavailable', () async {
    await write('proc/meminfo', 'MemTotal: unknown kB\n');
    expect(await specs.physicalMemoryBytes, isNull);
  });

  const cpu = 'sys/devices/system/cpu/cpufreq';
  test('when policies differ, it should report the fastest in whole MHz', () async {
    await write('$cpu/policy0/cpuinfo_max_freq', '1700000\n');
    await write('$cpu/policy4/cpuinfo_max_freq', '2499999\n');
    await write('$cpu/boost', '1');
    expect(await specs.maxCpuFrequencyMHz, 2499);
  });

  for (final value in [null, '0', 'unknown']) {
    test('when a policy reports $value, it should avoid reporting a partial maximum', () async {
      await write('$cpu/policy0/cpuinfo_max_freq', '1600000');
      await write('$cpu/policy4/${value == null ? 'other' : 'cpuinfo_max_freq'}', value ?? '');
      expect(await specs.maxCpuFrequencyMHz, isNull);
    });
  }
}
