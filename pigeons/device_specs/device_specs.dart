import 'package:pigeon/pigeon.dart';

/// Defines native operations for device specifications.
@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/gen/device_specs/device_specs.g.dart',
    kotlinOut: 'lib/src/gen/device_specs/android/DeviceSpecs.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.ventairy.oh_my_flutter.device_specs'),
    swiftOut: 'lib/src/gen/device_specs/apple/DeviceSpecs.g.swift',
    swiftOptions: SwiftOptions(errorClassName: 'DeviceSpecsPigeonError'),
    cppHeaderOut: 'lib/src/gen/device_specs/windows/device_specs.g.h',
    cppSourceOut: 'lib/src/gen/device_specs/windows/device_specs.g.cpp',
    cppOptions: CppOptions(namespace: 'oh_my_flutter::device_specs'),
    dartPackageName: 'oh_my_flutter',
  ),
)
@HostApi()
abstract class DeviceSpecsHostApi {
  /// Reads the platform model identifier.
  String? getModel();

  /// Reads the total physical memory visible to the system.
  int? getPhysicalMemoryBytes();

  /// Reads the logical processor count.
  int? getProcessorCount();

  /// Reads CPU frequency limits without blocking the Android UI thread.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  int? getMaxCpuFrequencyMHz();
}
