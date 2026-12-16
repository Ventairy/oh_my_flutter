part of 'device_test.dart';

final class _FakeDeviceCamera implements DeviceCamera {
  const new();

  @override
  Future<DeviceCameraPermissionStatus> get permissionStatus async => DeviceCameraPermissionStatus.granted;

  @override
  Future<DeviceCameraPermissionStatus> requestPermission() => permissionStatus;

  @override
  Future<XFile?> takePicture({
    DeviceCameraFacing facing = DeviceCameraFacing.back,
    bool requestPermission = true,
  }) async => null;

  @override
  Future<bool> openCameraSettings({void Function()? onResume}) async => false;
}
