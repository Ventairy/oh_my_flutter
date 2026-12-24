import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter/src/device/device_specs/device_specs_platform.dart';
import 'package:oh_my_flutter/src/device/device_specs/pigeon_device_specs.dart';
import 'package:oh_my_flutter/src/gen/device_specs/device_specs.g.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final original = DeviceSpecsPlatform.instance;
  const specs = DeviceSpecs();
  setUp(() => DeviceSpecsPlatform.instance = PigeonDeviceSpecs());
  tearDown(() => DeviceSpecsPlatform.instance = original);

  test('when all host channels reply, it should preserve field order and 64-bit byte counts', () async {
    for (final entry in const {
      'getModel': 'iPhone11,8',
      'getPhysicalMemoryBytes': 8589934592,
      'getProcessorCount': 8,
      'getMaxCpuFrequencyMHz': 2400,
    }.entries) {
      final channel = BasicMessageChannel<Object?>(
        'dev.flutter.pigeon.oh_my_flutter.DeviceSpecsHostApi.${entry.key}',
        DeviceSpecsHostApi.pigeonChannelCodec,
      );
      messenger.setMockDecodedMessageHandler(channel, (_) async => [entry.value]);
      addTearDown(() => messenger.setMockDecodedMessageHandler(channel, null));
    }
    expect(await (specs.model, specs.physicalMemoryBytes, specs.processorCount, specs.maxCpuFrequencyMHz).wait, (
      'iPhone11,8',
      8589934592,
      8,
      2400,
    ));
  });

  test('when the host is missing, it should return null', () async {
    expect(await specs.model, isNull);
  });
}
