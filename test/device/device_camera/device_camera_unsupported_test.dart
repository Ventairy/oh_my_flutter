import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter/src/device/device_camera/device_camera_unsupported.dart';

void main() {
  final platform = DeviceCameraPlatformImplementation();
  for (final operation in {
    'check': platform.checkPermission,
    'request': platform.requestPermission,
    'capture': () => platform.takePicture(facing: DeviceCameraFacing.front),
    'settings': platform.openCameraSettings,
  }.entries) {
    test('when ${operation.key} is unsupported, it should report unsupportedPlatform', () {
      expect(
        operation.value(),
        throwsA(
          isA<DeviceCameraException>().having(
            (e) => e.reason,
            'reason',
            DeviceCameraExceptionReason.unsupportedPlatform,
          ),
        ),
      );
    });
  }
}
