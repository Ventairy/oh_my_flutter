import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter/src/device/device_camera/pigeon_device_camera.dart';
import 'package:oh_my_flutter/src/gen/device_camera/device_camera.g.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = BasicMessageChannel<Object?>(
    'dev.flutter.pigeon.oh_my_flutter.DeviceCameraHostApi.checkPermission',
    DeviceCameraHostApi.pigeonChannelCodec,
  );
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockDecodedMessageHandler(channel, null));
  for (final status in DeviceCameraPlatformPermission.values) {
    test('when native access is ${status.name}, it should return the matching permission', () async {
      messenger.setMockDecodedMessageHandler(channel, (_) async => [status]);
      expect((await PigeonDeviceCameraPlatform().checkPermission()).name, status.name);
    });
  }
  test('when setup is missing, it should report configurationMissing', () {
    messenger.setMockDecodedMessageHandler(channel, (_) async => ['configurationMissing', null, null]);
    expect(
      PigeonDeviceCameraPlatform().checkPermission(),
      throwsA(
        isA<DeviceCameraException>().having(
          (e) => e.reason,
          'reason',
          DeviceCameraExceptionReason.configurationMissing,
        ),
      ),
    );
  });
}
