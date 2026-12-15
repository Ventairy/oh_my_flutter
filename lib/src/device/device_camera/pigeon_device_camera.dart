import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../exceptions/device_camera_exception.dart';
import '../../exceptions/device_camera_exception_reason.dart';
import '../../gen/device_camera/device_camera.g.dart';
import 'device_camera_facing.dart';
import 'device_camera_permission_status.dart';
import 'device_camera_platform.dart';

/// Connects mobile camera authorization to system photo capture.
final class PigeonDeviceCameraPlatform extends DeviceCameraPlatform {
  /// Creates camera access for the current application.
  new() : _api = DeviceCameraHostApi(), _picker = ImagePicker();

  /// Creates camera access with substitute services.
  @visibleForTesting
  new test({required this._api, required this._picker});

  final DeviceCameraHostApi _api;
  final ImagePicker _picker;
  Future<DeviceCameraPermissionStatus>? _permission;
  Future<XFile?>? _capture;

  @override
  Future<DeviceCameraPermissionStatus> checkPermission() => _run(() async => _status(await _api.checkPermission()));

  @override
  Future<DeviceCameraPermissionStatus> requestPermission() {
    return _permission ??=
        _run(() async {
          final current = await _api.checkPermission();
          return switch (current) {
            DeviceCameraPlatformPermission.notDetermined ||
            DeviceCameraPlatformPermission.denied => _status(await _api.requestPermission()),
            _ => _status(current),
          };
        }).whenComplete(() {
          _permission = null;
        });
  }

  @override
  Future<XFile?> takePicture({required DeviceCameraFacing facing}) {
    return _capture ??=
        _run(() async {
          if (!await _api.isAvailable(facing.isFront)) {
            throw const DeviceCameraException(DeviceCameraExceptionReason.cameraUnavailable);
          }
          return await _picker.pickImage(
            source: ImageSource.camera,
            preferredCameraDevice: switch (facing) {
              DeviceCameraFacing.front => CameraDevice.front,
              DeviceCameraFacing.back => CameraDevice.rear,
            },
            requestFullMetadata: false,
          );
        }).whenComplete(() {
          _capture = null;
        });
  }

  @override
  Future<bool> openCameraSettings() => _run(_api.openCameraSettings);

  DeviceCameraPermissionStatus _status(DeviceCameraPlatformPermission value) => switch (value) {
    DeviceCameraPlatformPermission.notDetermined => DeviceCameraPermissionStatus.notDetermined,
    DeviceCameraPlatformPermission.denied => DeviceCameraPermissionStatus.denied,
    DeviceCameraPlatformPermission.deniedForever => DeviceCameraPermissionStatus.deniedForever,
    DeviceCameraPlatformPermission.restricted => DeviceCameraPermissionStatus.restricted,
    DeviceCameraPlatformPermission.granted => DeviceCameraPermissionStatus.granted,
    DeviceCameraPlatformPermission.notRequired => DeviceCameraPermissionStatus.notRequired,
  };

  Future<T> _run<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on DeviceCameraException {
      rethrow;
    } on Object catch (error) {
      final reason = switch (error) {
        PlatformException(code: 'configurationMissing') => DeviceCameraExceptionReason.configurationMissing,
        PlatformException(code: 'no_available_camera') => DeviceCameraExceptionReason.cameraUnavailable,
        PlatformException(code: 'camera_access_restricted') => DeviceCameraExceptionReason.permissionPermanentlyDenied,
        PlatformException(code: 'camera_access_denied') => DeviceCameraExceptionReason.permissionDenied,
        _ => DeviceCameraExceptionReason.operationUnavailable,
      };
      throw DeviceCameraException(reason, cause: error);
    }
  }
}
