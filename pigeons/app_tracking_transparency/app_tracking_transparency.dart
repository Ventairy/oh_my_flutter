import 'package:pigeon/pigeon.dart';

/// Authorization reported by Apple.
enum NativeTrackingStatus { notDetermined, restricted, denied, authorized }

/// Reads and requests the running app’s tracking authorization.
@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/gen/app_tracking_transparency/app_tracking_transparency.g.dart',
    swiftOut: 'lib/src/gen/app_tracking_transparency/apple/AppTrackingTransparency.g.swift',
    swiftOptions: SwiftOptions(errorClassName: 'AppTrackingTransparencyPigeonError'),
    dartPackageName: 'oh_my_flutter',
  ),
)
@HostApi()
// Pigeon requires an abstract host API for this operation.
abstract class AppTrackingTransparencyHostApi {
  /// Reads the current authorization.
  NativeTrackingStatus authorizationStatus();

  /// Requests tracking authorization from Apple.
  @async
  NativeTrackingStatus requestAuthorization();
}
