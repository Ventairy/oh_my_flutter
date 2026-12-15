import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' show CameraDevice, ImagePicker, ImageSource;
import 'package:mocktail/mocktail.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter/src/device/device_camera/device_camera_platform.dart';
import 'package:oh_my_flutter/src/device/device_camera/pigeon_device_camera.dart';
import 'package:oh_my_flutter/src/gen/device_camera/device_camera.g.dart';

part '_mock_camera_api.dart';
part '_mock_picker.dart';

void main() {
  const camera = DeviceCamera();
  final picture = XFile('picture.jpg');
  late _MockCameraApi api;
  late _MockPicker picker;
  Future<XFile?> pick() => picker.pickImage(source: ImageSource.camera, requestFullMetadata: false);
  Future<XFile?> pickFront() => picker.pickImage(
    source: ImageSource.camera,
    preferredCameraDevice: CameraDevice.front,
    requestFullMetadata: false,
  );
  void status(DeviceCameraPlatformPermission value) => when(api.checkPermission).thenAnswer((_) async => value);
  Matcher failure(DeviceCameraExceptionReason reason) =>
      throwsA(isA<DeviceCameraException>().having((e) => e.reason, 'reason', reason));

  setUp(() {
    final original = DeviceCameraPlatform.instance;
    addTearDown(() => DeviceCameraPlatform.instance = original);
    api = _MockCameraApi();
    picker = _MockPicker();
    DeviceCameraPlatform.instance = PigeonDeviceCameraPlatform.test(api: api, picker: picker);
    status(DeviceCameraPlatformPermission.granted);
    when(() => api.isAvailable(false)).thenAnswer((_) async => true);
    when(() => api.isAvailable(true)).thenAnswer((_) async => true);
    when(pick).thenAnswer((_) async => picture);
    when(pickFront).thenAnswer((_) async => picture);
  });

  test('when checking access, it should never request permission', () async {
    status(DeviceCameraPlatformPermission.notDetermined);
    await camera.permissionStatus;
    verifyNever(api.requestPermission);
  });

  for (final permission in DeviceCameraPlatformPermission.values) {
    final requestable =
        permission == DeviceCameraPlatformPermission.denied ||
        permission == DeviceCameraPlatformPermission.notDetermined;
    test('when permission is ${permission.name}, it should only prompt if necessary', () async {
      status(permission);
      if (requestable) {
        when(api.requestPermission).thenAnswer((_) async => DeviceCameraPlatformPermission.granted);
      }
      expect((await camera.requestPermission()).name, requestable ? 'granted' : permission.name);
    });
  }

  for (final permission in [DeviceCameraPlatformPermission.denied, DeviceCameraPlatformPermission.deniedForever]) {
    test('when the user replies ${permission.name}, it should return the denial', () async {
      status(DeviceCameraPlatformPermission.notDetermined);
      when(api.requestPermission).thenAnswer((_) async => permission);
      expect((await camera.requestPermission()).name, permission.name);
    });
  }

  test('when access is missing, it should request before capturing', () async {
    status(DeviceCameraPlatformPermission.denied);
    when(api.requestPermission).thenAnswer((_) async => DeviceCameraPlatformPermission.granted);
    expect(await camera.takePicture(), same(picture));
  });
  test('when permission is unnecessary, it should capture directly', () async {
    status(DeviceCameraPlatformPermission.notRequired);
    expect(await camera.takePicture(), same(picture));
  });
  test('when prompting is disabled, it should fail without requesting access', () {
    status(DeviceCameraPlatformPermission.notDetermined);
    expect(camera.takePicture(requestPermission: false), failure(DeviceCameraExceptionReason.permissionDenied));
  });
  test('when the prompt is rejected, it should fail capture', () {
    status(DeviceCameraPlatformPermission.denied);
    when(api.requestPermission).thenAnswer((_) async => DeviceCameraPlatformPermission.denied);
    expect(camera.takePicture(), failure(DeviceCameraExceptionReason.permissionDenied));
  });
  for (final permission in [DeviceCameraPlatformPermission.deniedForever, DeviceCameraPlatformPermission.restricted]) {
    test('when access is ${permission.name}, it should report permanent denial during capture', () {
      status(permission);
      expect(camera.takePicture(), failure(DeviceCameraExceptionReason.permissionPermanentlyDenied));
    });
  }
  test('when permission requests overlap, it should share the prompt', () async {
    status(DeviceCameraPlatformPermission.denied);
    when(api.requestPermission).thenAnswer((_) async => DeviceCameraPlatformPermission.granted);
    await Future.wait([camera.requestPermission(), camera.requestPermission()]);
    verify(api.requestPermission).called(1);
  });
  test('when a permission request fails, it should allow retry', () async {
    status(DeviceCameraPlatformPermission.denied);
    when(api.requestPermission).thenThrow(PlatformException(code: 'busy'));
    try {
      await camera.requestPermission();
    } on DeviceCameraException {
      status(DeviceCameraPlatformPermission.granted);
    }
    expect(await camera.requestPermission(), DeviceCameraPermissionStatus.granted);
  });
  test('when facing is omitted, it should request the back camera', () async {
    await camera.takePicture();
    verify(pick).called(1);
  });
  test('when facing is front, it should request the front camera', () async {
    await camera.takePicture(facing: DeviceCameraFacing.front);
    verify(pickFront).called(1);
  });
  test('when the front camera is unavailable, it should report cameraUnavailable', () {
    when(() => api.isAvailable(true)).thenAnswer((_) async => false);
    expect(
      camera.takePicture(facing: DeviceCameraFacing.front),
      failure(DeviceCameraExceptionReason.cameraUnavailable),
    );
  });
  test('when different facings overlap, it should keep the active camera selection', () async {
    await Future.wait([camera.takePicture(facing: DeviceCameraFacing.front), camera.takePicture()]);
    verifyNever(pick);
  });
  test('when changing facing after capture, it should open the requested camera', () async {
    await camera.takePicture(facing: DeviceCameraFacing.front);
    await camera.takePicture(facing: DeviceCameraFacing.back);
    verify(pick).called(1);
  });
  test('when capturing, it should return the camera file without requesting full metadata', () async {
    expect(await camera.takePicture(), same(picture));
  });
  test('when capture is cancelled, it should return null', () async {
    when(pick).thenAnswer((_) async => null);
    expect(await camera.takePicture(), isNull);
  });
  test('when captures overlap, it should open one camera', () async {
    await Future.wait([camera.takePicture(), camera.takePicture()]);
    verify(pick).called(1);
  });
  for (final outcome in ['success', 'cancel', 'failure']) {
    test('when capture ends in $outcome, it should allow fresh capture', () async {
      if (outcome == 'cancel') when(pick).thenAnswer((_) async => null);
      if (outcome == 'failure') when(pick).thenThrow(PlatformException(code: 'busy'));
      try {
        await camera.takePicture();
      } on DeviceCameraException {
        if (outcome != 'failure') rethrow;
      }
      when(pick).thenAnswer((_) async => picture);
      await camera.takePicture();
      verify(pick).called(2);
    });
  }
  test('when hardware is unavailable, it should report cameraUnavailable', () {
    when(() => api.isAvailable(false)).thenAnswer((_) async => false);
    expect(camera.takePicture(), failure(DeviceCameraExceptionReason.cameraUnavailable));
  });
  testWidgets('when settings only take focus, it should run onResume on return', (tester) async {
    when(api.openCameraSettings).thenAnswer((_) async => true);
    var calls = 0;
    await const DeviceCamera().openCameraSettings(onResume: () => calls++);
    await tester.pump(Duration.zero);
    final before = calls;
    tester.binding.handleAppLifecycleStateChanged(.inactive);
    tester.binding.handleAppLifecycleStateChanged(.resumed);
    await tester.pump(Duration.zero);
    expect((before, calls), (0, 1));
  });

  for (final result in [true, false]) {
    test('when opening settings returns $result, it should relay the result', () async {
      when(api.openCameraSettings).thenAnswer((_) async => result);
      expect(await camera.openCameraSettings(), result);
    });
  }
  for (final entry in {
    'no_available_camera': DeviceCameraExceptionReason.cameraUnavailable,
    'camera_access_restricted': DeviceCameraExceptionReason.permissionPermanentlyDenied,
    'camera_access_denied': DeviceCameraExceptionReason.permissionDenied,
    'already_active': DeviceCameraExceptionReason.operationUnavailable,
  }.entries) {
    test('when the picker reports ${entry.key}, it should expose ${entry.value.name}', () {
      when(pick).thenThrow(PlatformException(code: entry.key));
      expect(camera.takePicture(), failure(entry.value));
    });
  }
  test('when a native failure occurs, it should preserve the cause', () {
    final cause = StateError('error');
    when(api.checkPermission).thenThrow(cause);
    expect(camera.permissionStatus, throwsA(isA<DeviceCameraException>().having((e) => e.cause, 'cause', same(cause))));
  });
}
