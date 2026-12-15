import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/gen/device_camera/device_camera.g.dart',
    kotlinOut: 'lib/src/gen/device_camera/android/DeviceCamera.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.ventairy.oh_my_flutter.device_camera'),
    swiftOut: 'lib/src/gen/device_camera/apple/DeviceCamera.g.swift',
    swiftOptions: SwiftOptions(errorClassName: 'DeviceCameraPigeonError'),
    dartPackageName: 'oh_my_flutter',
  ),
)
enum DeviceCameraPlatformPermission {
  notDetermined,
  denied,
  deniedForever,
  restricted,
  granted,
  notRequired,
}

@HostApi()
abstract class DeviceCameraHostApi {
  DeviceCameraPlatformPermission checkPermission();

  @asyncCallback
  DeviceCameraPlatformPermission requestPermission();

  @asyncCallback
  bool openCameraSettings();

  bool isAvailable(bool front);
}
