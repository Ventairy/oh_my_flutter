import 'device_specs_platform.dart';

/// Leaves all readings unavailable on unsupported runtimes.
final class DeviceSpecsBackend extends DeviceSpecsPlatform {
  /// Creates a reader with no platform dependencies.
  new create();
}
