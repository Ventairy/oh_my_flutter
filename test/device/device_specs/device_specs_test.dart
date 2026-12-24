import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_platform.dart';

part '_mock_device_specs_platform.dart';

void main() {
  const specs = DeviceSpecs();
  final original = DeviceSpecsPlatform.instance;
  late _MockDeviceSpecsPlatform platform;
  setUp(() {
    platform = .new();
    DeviceSpecsPlatform.instance = platform;
  });
  tearDown(() => DeviceSpecsPlatform.instance = original);

  test('when only the model is requested, it should leave every other property unread', () async {
    final reads = <String>[];
    Future<T> read<T>(String field, T value) async {
      reads.add(field);
      return value;
    }

    when(() => platform.model).thenAnswer((_) => read('model', 'Example'));
    when(() => platform.physicalMemoryBytes).thenAnswer((_) => read('memory', 8589934592));
    when(() => platform.processorCount).thenAnswer((_) => read('processors', 8));
    when(() => platform.maxCpuFrequencyMHz).thenAnswer((_) => read('frequency', 2400));
    await specs.model;
    expect(reads, ['model']);
  });

  test('when the model is empty, it should be unavailable', () async {
    when(() => platform.model).thenAnswer((_) async => '');
    expect(await specs.model, isNull);
  });

  test('when one host read fails, it should preserve the other readings', () async {
    when(() => platform.model).thenAnswer((_) async => 'Example');
    when(() => platform.processorCount).thenAnswer((_) async => 8);
    when(() => platform.physicalMemoryBytes).thenAnswer((_) async => 8589934592);
    when(() => platform.maxCpuFrequencyMHz).thenAnswer((_) async => throw StateError('restricted'));
    expect(await (specs.model, specs.processorCount, specs.physicalMemoryBytes, specs.maxCpuFrequencyMHz).wait, (
      'Example',
      8,
      8589934592,
      null,
    ));
  });

  test('when readings fail or are invalid, it should keep the utility available', () async {
    when(() => platform.model).thenThrow(StateError('unavailable'));
    when(() => platform.processorCount).thenAnswer((_) async => 0);
    when(() => platform.physicalMemoryBytes).thenAnswer((_) async => -1);
    when(() => platform.maxCpuFrequencyMHz).thenAnswer((_) async => null);
    expect(await (specs.model, specs.processorCount, specs.physicalMemoryBytes, specs.maxCpuFrequencyMHz).wait, (
      null,
      null,
      null,
      null,
    ));
  });
}
