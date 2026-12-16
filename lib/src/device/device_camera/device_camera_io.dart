import 'dart:io';

import 'package:image_picker/image_picker.dart' show XFile;

import 'device_camera_facing.dart';
import 'device_camera_permission_status.dart';
import 'device_camera_platform.dart';
import 'device_camera_unsupported.dart' as unsupported;
import 'pigeon_device_camera.dart';

/// Selects camera support for this operating system.
final class DeviceCameraPlatformImplementation extends DeviceCameraPlatform {
  /// Creates access to the current platform's camera.
  new()
    : _platform = Platform.isAndroid || Platform.isIOS
          ? PigeonDeviceCameraPlatform()
          : unsupported.DeviceCameraPlatformImplementation();

  final DeviceCameraPlatform _platform;

  @override
  Future<DeviceCameraPermissionStatus> checkPermission() => _platform.checkPermission();

  @override
  Future<DeviceCameraPermissionStatus> requestPermission() => _platform.requestPermission();

  @override
  Future<XFile?> takePicture({required DeviceCameraFacing facing}) => _platform.takePicture(facing: facing);

  @override
  Future<bool> openCameraSettings() => _platform.openCameraSettings();
}
