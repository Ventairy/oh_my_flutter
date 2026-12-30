import 'package:flutter/widgets.dart' show Locale, ObjectKey;

import '../../async/async_join/async_join.dart';
import '../../exceptions/device_location_exception.dart';
import '../../exceptions/device_location_exception_reason.dart';
import '../device_settings_resume.dart';
import 'device_location_address.dart';
import 'device_location_coordinates.dart';
import 'device_location_permission_status.dart';
import 'device_location_platform.dart';

/// Manages foreground location permission and retrieves device location data.
///
/// ```dart
/// final coordinates = await const DeviceLocation().getCurrentCoordinates();
/// print('${coordinates.latitude}, ${coordinates.longitude}');
/// final address = await const DeviceLocation().getCurrentAddress();
/// print(address.street ?? address.formattedAddress);
/// ```
///
/// Handle [DeviceLocationException] when a requested operation is unavailable.
/// Other platforms complete with [DeviceLocationExceptionReason.unsupportedPlatform].
///
/// See the [device location guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/device_location.md)
/// for platform setup and failure handling.
interface class DeviceLocation {
  /// Creates a utility for managing the device's foreground location access.
  const new();

  static final AsyncJoinFamily<ObjectKey, DeviceLocationPermissionStatus> _permissionJoins = AsyncJoin.family();
  static final AsyncJoinFamily<ObjectKey, DeviceLocationCoordinates> _coordinateJoins = AsyncJoin.family();
  static final AsyncJoinFamily<({ObjectKey platform, ObjectKey coordinates, String? locale}), DeviceLocationAddress>
  _addressJoins = AsyncJoin.family();

  /// Reports the application's current foreground location permission.
  ///
  /// This getter never displays a permission prompt. Android reports
  /// [DeviceLocationPermissionStatus.denied] whenever permission is ungranted because
  /// a status check cannot reliably distinguish an initial state from a
  /// permanent denial.
  ///
  /// Throws [DeviceLocationException] when host configuration is missing or
  /// the operation is unavailable on the current platform.
  Future<DeviceLocationPermissionStatus> get permissionStatus {
    return _run(DeviceLocationPlatform.instance.checkPermission);
  }

  /// Requests foreground location permission and returns the resulting status.
  ///
  /// Already-granted, permanently denied, or restricted permission completes
  /// with its current status without displaying another system prompt.
  /// Overlapping calls share one native permission request.
  ///
  /// This method does not require system location services to be enabled.
  /// Throws [DeviceLocationException] when host configuration is missing or
  /// the operation cannot be completed.
  Future<DeviceLocationPermissionStatus> requestPermission() {
    return _requestPermission(DeviceLocationPlatform.instance);
  }

  /// Retrieves fresh foreground coordinates at the best available accuracy.
  ///
  /// When [requestPermission] is true and permission is missing, the operating
  /// system may display its permission prompt. When it is false, this method
  /// never prompts and throws [DeviceLocationException] for missing permission.
  /// Reduced or approximate accuracy selected by the user remains valid.
  ///
  /// Overlapping acquisitions share one native coordinates request. A call
  /// made after that request completes starts a fresh request.
  Future<DeviceLocationCoordinates> getCurrentCoordinates({bool requestPermission = true}) =>
      _readCoordinates(DeviceLocationPlatform.instance, requestPermission: requestPermission);

  /// Retrieves the device-formatted address for fresh foreground coordinates.
  ///
  /// Select a component such as [DeviceLocationAddress.street], or use
  /// [DeviceLocationAddress.formattedAddress] when the device provides a
  /// display-ready address. Components are nullable because device geocoders
  /// can return partial results.
  ///
  /// When [requestPermission] is true and permission is missing, the operating
  /// system may display its permission prompt. When it is false, this method
  /// never prompts and reports the same permission failures as
  /// [getCurrentCoordinates]. [locale] is a best-effort preference; when it is
  /// null, the device locale is used.
  ///
  /// After fresh coordinates are available, reverse geocoding has a 30-second
  /// deadline. Exceeding it reports
  /// [DeviceLocationExceptionReason.operationUnavailable].
  ///
  /// Overlapping calls for the same coordinate acquisition and locale share
  /// one reverse-geocoding request. Later calls acquire fresh coordinates and
  /// do not use a completed address as a cache.
  ///
  /// Throws [DeviceLocationException] with
  /// [DeviceLocationExceptionReason.operationUnavailable] when the device
  /// cannot provide a usable address.
  Future<DeviceLocationAddress> getCurrentAddress({
    bool requestPermission = true,
    Locale? locale,
  }) async {
    try {
      final platform = DeviceLocationPlatform.instance;
      final coordinates = await _readCoordinates(platform, requestPermission: requestPermission);
      final languageTag = locale?.toLanguageTag();

      // Equal coordinates can belong to separate acquisitions.
      final key = (platform: ObjectKey(platform), coordinates: ObjectKey(coordinates), locale: languageTag);
      return await _addressJoins[key](
        () => platform.getAddress(coordinates: coordinates, localeIdentifier: languageTag),
      );
    } on DeviceLocationException {
      rethrow;
    } on Object catch (error) {
      throw DeviceLocationException(
        DeviceLocationExceptionReason.operationUnavailable,
        cause: error,
      );
    }
  }

  /// Opens the deepest supported system settings page for location access.
  ///
  /// Android and iOS open the application's settings page, where users can
  /// change its location permission. Returns whether the operating system
  /// accepted the navigation request. This method never requests permission.
  ///
  /// If settings open, [onResume] runs once when the app regains focus,
  /// including in split-screen. Recheck [permissionStatus] before continuing.
  /// Opening camera or location settings again replaces any pending callback.
  Future<bool> openLocationSettings({void Function()? onResume}) => _run(
    () => DeviceSettingsResume.open(
      launch: DeviceLocationPlatform.instance.openLocationSettings,
      onResume: onResume,
    ),
  );

  Future<DeviceLocationPermissionStatus> _requestPermission(DeviceLocationPlatform platform) {
    return _permissionJoins[ObjectKey(platform)](() async {
      final permission = await _run(platform.checkPermission);
      return switch (permission) {
        DeviceLocationPermissionStatus.notDetermined ||
        DeviceLocationPermissionStatus.denied => await _run(platform.requestPermission),
        DeviceLocationPermissionStatus.deniedForever ||
        DeviceLocationPermissionStatus.restricted ||
        DeviceLocationPermissionStatus.whileInUse ||
        DeviceLocationPermissionStatus.always => permission,
      };
    });
  }

  Future<DeviceLocationCoordinates> _readCoordinates(
    DeviceLocationPlatform platform, {
    required bool requestPermission,
  }) async {
    if (!await _run(platform.isServiceEnabled)) {
      throw const DeviceLocationException(DeviceLocationExceptionReason.servicesDisabled);
    }

    var permission = await _run(platform.checkPermission);
    if (requestPermission && !permission.isGranted) permission = await _requestPermission(platform);

    switch (permission) {
      case DeviceLocationPermissionStatus.notDetermined:
      case DeviceLocationPermissionStatus.denied:
        throw const DeviceLocationException(DeviceLocationExceptionReason.permissionDenied);
      case DeviceLocationPermissionStatus.deniedForever:
      case DeviceLocationPermissionStatus.restricted:
        throw const DeviceLocationException(DeviceLocationExceptionReason.permissionPermanentlyDenied);
      case DeviceLocationPermissionStatus.whileInUse:
      case DeviceLocationPermissionStatus.always:
        return await _coordinateJoins[ObjectKey(platform)](
          () => _run(platform.getCurrentCoordinates, failure: .coordinatesUnavailable),
        );
    }
  }

  Future<T> _run<T>(
    Future<T> Function() operation, {
    DeviceLocationExceptionReason failure = .operationUnavailable,
  }) async {
    try {
      return await operation();
    } on DeviceLocationException {
      rethrow;
    } on Exception catch (error) {
      throw DeviceLocationException(failure, cause: error);
    }
  }
}
