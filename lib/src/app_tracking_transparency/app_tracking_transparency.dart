import 'package:flutter/foundation.dart';

import '../gen/app_tracking_transparency/app_tracking_transparency.g.dart';
import 'app_tracking_transparency_status.dart';

/// Access the current app’s tracking authorization on iPhone and iPad.
///
/// See the [tracking authorization guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/app_tracking_transparency.md).
class AppTrackingTransparency {
  /// Creates a utility for the current app’s tracking authorization.
  const new();

  static final _hostApi = AppTrackingTransparencyHostApi();
  static bool get _isSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Reads the current authorization without showing a prompt.
  ///
  /// Returns [AppTrackingTransparencyStatus.unsupported] on other platforms.
  Future<AppTrackingTransparencyStatus> get authorizationStatus async =>
      _isSupported ? _toStatus(await _hostApi.authorizationStatus()) : AppTrackingTransparencyStatus.unsupported;

  /// Asks Apple to present its tracking prompt and returns the resulting status.
  ///
  /// Call while the app is active and any other permission prompt has closed.
  /// Include `NSUserTrackingUsageDescription` in the app's `Info.plist`.
  /// Returns [AppTrackingTransparencyStatus.unsupported] on other platforms.
  Future<AppTrackingTransparencyStatus> requestAuthorization() async =>
      _isSupported ? _toStatus(await _hostApi.requestAuthorization()) : AppTrackingTransparencyStatus.unsupported;

  static AppTrackingTransparencyStatus _toStatus(NativeTrackingStatus status) => switch (status) {
    NativeTrackingStatus.notDetermined => AppTrackingTransparencyStatus.notDetermined,
    NativeTrackingStatus.denied => AppTrackingTransparencyStatus.denied,
    NativeTrackingStatus.restricted => AppTrackingTransparencyStatus.restricted,
    NativeTrackingStatus.authorized => AppTrackingTransparencyStatus.authorized,
  };
}
