/// Describes whether the current app may track activity across companies.
enum AppTrackingTransparencyStatus {
  /// The person has not made a choice.
  notDetermined,

  /// The system restricts tracking for this app.
  restricted,

  /// The app does not have permission to track.
  denied,

  /// The app has permission to track.
  authorized,

  /// This platform does not support Apple’s tracking prompt.
  unsupported;

  /// Whether the app has permission to track.
  bool get isAuthorized => this == authorized;
}
