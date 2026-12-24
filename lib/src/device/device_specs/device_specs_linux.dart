import 'dart:io';

import 'package:meta/meta.dart';

import 'device_specs_platform.dart';

/// Reads the hardware information exposed by Linux.
final class LinuxDeviceSpecs extends DeviceSpecsPlatform {
  /// Uses the running system's kernel files.
  new() : _root = '';

  /// Uses fixtures under a temporary directory.
  @visibleForTesting
  new test(this._root);

  static final _totalMemory = RegExp(r'^MemTotal:[ \t]+([0-9]+)[ \t]+kB$', multiLine: true);
  static final _cpuPolicy = RegExp(r'[/\\]policy[0-9]+$');

  final String _root;

  @override
  Future<String?> get model async {
    final name = await File('$_root/sys/class/dmi/id/product_name').readAsString();
    return name.endsWith('\n') ? name.substring(0, name.length - 1) : name;
  }

  @override
  Future<int?> get physicalMemoryBytes async {
    final info = await File('$_root/proc/meminfo').readAsString();
    final match = _totalMemory.firstMatch(info);
    if (match == null) return null;
    final totalKiB = int.tryParse(match[1]!);
    return totalKiB == null ? null : totalKiB * 1024;
  }

  @override
  Future<int?> get processorCount async => Platform.numberOfProcessors;

  @override
  Future<int?> get maxCpuFrequencyMHz async {
    final directory = Directory('$_root/sys/devices/system/cpu/cpufreq');
    var maximumKHz = 0;
    await for (final entry in directory.list()) {
      if (!_cpuPolicy.hasMatch(entry.path)) continue;
      final value = await File('${entry.path}/cpuinfo_max_freq').readAsString();
      final frequencyKHz = int.tryParse(value.trim());
      if (frequencyKHz == null || frequencyKHz <= 0) return null;
      if (frequencyKHz > maximumKHz) maximumKHz = frequencyKHz;
    }
    return maximumKHz == 0 ? null : maximumKHz ~/ 1000;
  }
}
