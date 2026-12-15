/// Identifies why a camera operation could not be completed.
enum DeviceCameraExceptionReason {
  /// The application lacks permission to take a picture.
  permissionDenied,

  /// Access requires a change in system settings or policy.
  permissionPermanentlyDenied,

  /// The device has no usable camera or camera application.
  cameraUnavailable,

  /// The application is missing required camera permission setup.
  configurationMissing,

  /// The operating system does not support this camera utility.
  unsupportedPlatform,

  /// The system could not complete the camera operation.
  operationUnavailable,
}
