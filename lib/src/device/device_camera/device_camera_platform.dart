import 'package:image_picker/image_picker.dart' show XFile;

import 'device_camera_facing.dart';
import 'device_camera_permission_status.dart';
import 'device_camera_unsupported.dart' if (dart.library.io) 'device_camera_io.dart' as implementation;

/// Provides platform operations for camera access.
abstract class DeviceCameraPlatform {
  /// Creates a camera platform.
  const new();

  /// The camera implementation for this application.
  static DeviceCameraPlatform instance = implementation.DeviceCameraPlatformImplementation();

  /// Checks permission without prompting.
  Future<DeviceCameraPermissionStatus> checkPermission();

  /// Requests permission only if necessary.
  Future<DeviceCameraPermissionStatus> requestPermission();

  /// Captures a photo after authorization.
  Future<XFile?> takePicture({required DeviceCameraFacing facing});

  /// Opens the application's settings.
  Future<bool> openCameraSettings();
}
