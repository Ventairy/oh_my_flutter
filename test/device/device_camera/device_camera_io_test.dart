import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter/src/device/device_camera/device_camera_io.dart';

void main() {
  test('when running on desktop, it should select the unsupported camera', () {
    expect(
      DeviceCameraPlatformImplementation().checkPermission(),
      throwsA(
        isA<DeviceCameraException>().having((e) => e.reason, 'reason', DeviceCameraExceptionReason.unsupportedPlatform),
      ),
    );
  }, skip: Platform.isAndroid || Platform.isIOS);
}
