/// Tells applications whether they can proceed with camera access.
enum DeviceCameraPermissionStatus {
  /// The user has not responded to a camera permission request on iOS.
  notDetermined,

  /// Camera permission is missing. The app can try requesting it.
  ///
  /// Android also reports this before the first request and when it cannot
  /// distinguish a previous permanent denial from a first request.
  denied,

  /// The user must change camera access in system settings.
  deniedForever,

  /// System policy prevents the user from granting camera access.
  restricted,

  /// The application has camera permission.
  granted,

  /// Android can open the system camera without granting the app camera access.
  notRequired,
  ;

  /// Whether the application has been granted camera permission.
  bool get isGranted => this == granted;

  /// Whether the user must change camera access in system settings.
  bool get isDeniedForever => this == deniedForever;

  /// Whether permission allows taking a picture, subject to camera availability.
  bool get canTakePicture => isGranted || this == notRequired;
}
