import 'package:image_picker/image_picker.dart' show XFile;

import '../../exceptions/device_camera_exception.dart';
import '../../exceptions/device_camera_exception_reason.dart';
import 'device_camera_facing.dart';
import 'device_camera_permission_status.dart';
import 'device_camera_platform.dart';

/// Reports unavailable camera access outside Android and iOS.
final class DeviceCameraPlatformImplementation extends DeviceCameraPlatform {
  /// Creates an unsupported camera implementation.
  new();

  static const _error = DeviceCameraException(DeviceCameraExceptionReason.unsupportedPlatform);

  @override
  Future<DeviceCameraPermissionStatus> checkPermission() async => throw _error;

  @override
  Future<DeviceCameraPermissionStatus> requestPermission() async => throw _error;

  @override
  Future<XFile?> takePicture({required DeviceCameraFacing facing}) async => throw _error;

  @override
  Future<bool> openCameraSettings() async => throw _error;
}
