import 'package:image_picker/image_picker.dart' show XFile;

import '../../exceptions/device_camera_exception.dart';
import '../../exceptions/device_camera_exception_reason.dart';
import '../device_settings_resume.dart';
import 'device_camera_facing.dart';
import 'device_camera_permission_status.dart';
import 'device_camera_platform.dart';

/// Gives applications access to the device camera on Android and iOS.
///
/// Use directly or through `Device().camera`. Other platforms throw
/// [DeviceCameraException] with [DeviceCameraExceptionReason.unsupportedPlatform].
///
/// See the [device camera guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/device_camera.md)
/// for platform setup and permission handling.
interface class DeviceCamera {
  /// Creates a camera utility without requesting permission.
  const new();

  /// Returns the current camera permission without displaying a prompt.
  Future<DeviceCameraPermissionStatus> get permissionStatus => DeviceCameraPlatform.instance.checkPermission();

  /// Requests camera permission if needed and returns the resulting status.
  ///
  /// A user denial returns a status. Setup and platform failures throw
  /// [DeviceCameraException]. Overlapping requests share a single prompt.
  Future<DeviceCameraPermissionStatus> requestPermission() => DeviceCameraPlatform.instance.requestPermission();

  /// Opens the system camera and returns a temporary picture file.
  ///
  /// Returns null on cancellation. Copy the file to keep it across sessions.
  /// [facing] selects the initial camera and defaults to the back camera.
  /// Android camera apps may ignore this preference. On iOS, an unavailable
  /// camera results in [DeviceCameraExceptionReason.cameraUnavailable].
  /// Overlapping calls share the active capture and its camera selection.
  ///
  /// Set [requestPermission] to false to skip requesting missing permission.
  /// Throws [DeviceCameraException] if permission is missing after this step
  /// or the camera cannot take a picture.
  Future<XFile?> takePicture({
    DeviceCameraFacing facing = DeviceCameraFacing.back,
    bool requestPermission = true,
  }) async {
    final platform = DeviceCameraPlatform.instance;
    final permission = await (requestPermission ? platform.requestPermission() : platform.checkPermission());
    switch (permission) {
      case DeviceCameraPermissionStatus.notDetermined:
      case DeviceCameraPermissionStatus.denied:
        throw const DeviceCameraException(DeviceCameraExceptionReason.permissionDenied);
      case DeviceCameraPermissionStatus.deniedForever:
      case DeviceCameraPermissionStatus.restricted:
        throw const DeviceCameraException(DeviceCameraExceptionReason.permissionPermanentlyDenied);
      case DeviceCameraPermissionStatus.granted:
      case DeviceCameraPermissionStatus.notRequired:
        return await platform.takePicture(facing: facing);
    }
  }

  /// Opens this application's system settings and returns whether they opened.
  ///
  /// If settings open, [onResume] runs once when the app regains focus,
  /// including in split-screen. Recheck [permissionStatus] before continuing.
  /// Opening camera or location settings again replaces any pending callback.
  Future<bool> openCameraSettings({void Function()? onResume}) => DeviceSettingsResume.open(
    launch: DeviceCameraPlatform.instance.openCameraSettings,
    onResume: onResume,
  );
}
