import 'device_camera_exception_reason.dart';

/// Reports why a requested device-camera operation could not be completed.
///
/// Switch on [reason] to present application-owned recovery or localized
/// guidance. [cause] is available for diagnostics when the platform supplied
/// an underlying exception.
final class DeviceCameraException implements Exception {
  /// Creates a camera exception for [reason].
  const new(this.reason, {this.cause});

  /// The actionable reason the camera operation could not be completed.
  final DeviceCameraExceptionReason reason;

  /// The underlying exception that caused this failure, when available.
  final Object? cause;

  @override
  String toString() => 'DeviceCameraException(reason: ${reason.name})';
}
