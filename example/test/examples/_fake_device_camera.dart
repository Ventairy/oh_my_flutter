part of 'device_camera_example_test.dart';

final class _FakeDeviceCamera implements DeviceCamera {
  XFile? picture = XFile.fromData(
    base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='),
  );
  DeviceCameraFacing? capturedFacing;
  bool denied = false;

  @override
  Future<DeviceCameraPermissionStatus> get permissionStatus async => DeviceCameraPermissionStatus.notDetermined;

  @override
  Future<DeviceCameraPermissionStatus> requestPermission() async => DeviceCameraPermissionStatus.granted;

  @override
  Future<XFile?> takePicture({
    DeviceCameraFacing facing = DeviceCameraFacing.back,
    bool requestPermission = true,
  }) async {
    capturedFacing = facing;
    if (denied) throw const DeviceCameraException(DeviceCameraExceptionReason.permissionPermanentlyDenied);
    return picture;
  }

  @override
  Future<bool> openCameraSettings({void Function()? onResume}) async => true;
}
