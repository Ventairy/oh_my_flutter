import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

/// Demonstrates taking a picture and handling camera permission.
class DeviceCameraExample extends StatefulWidget {
  /// Creates an interactive photo preview.
  const new({this.camera = const DeviceCamera(), super.key});

  /// The camera used for capture and permission management.
  final DeviceCamera camera;

  @override
  State<DeviceCameraExample> createState() => _DeviceCameraExampleState();
}

class _DeviceCameraExampleState extends State<DeviceCameraExample> {
  Uint8List? _picture;
  String _status = 'Take a picture to preview it here.';
  bool _busy = false;
  DeviceCameraFacing _facing = DeviceCameraFacing.back;

  Future<void> _run(Future<String> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      _status = await action();
    } on DeviceCameraException catch (error) {
      _status = switch (error.reason) {
        DeviceCameraExceptionReason.permissionDenied => 'Camera permission denied.',
        DeviceCameraExceptionReason.permissionPermanentlyDenied => 'Check camera access in settings or device policy.',
        DeviceCameraExceptionReason.cameraUnavailable => 'No camera available.',
        DeviceCameraExceptionReason.unsupportedPlatform => 'Use an Android or iOS device.',
        DeviceCameraExceptionReason.configurationMissing => 'Camera setup is missing.',
        DeviceCameraExceptionReason.operationUnavailable => 'Camera operation unavailable.',
      };
    } on Exception {
      _status = 'Could not read the picture.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String> _capture() async {
    final file = await widget.camera.takePicture(facing: _facing);
    if (file == null) return 'Capture cancelled.';
    _picture = await file.readAsBytes();
    return 'Picture captured.';
  }

  @override
  Widget build(BuildContext context) {
    final camera = widget.camera;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        SegmentedButton<DeviceCameraFacing>(
          segments: const [
            ButtonSegment(value: DeviceCameraFacing.back, label: Text('Back')),
            ButtonSegment(value: DeviceCameraFacing.front, label: Text('Front')),
          ],
          selected: {_facing},
          onSelectionChanged: _busy ? null : (selection) => setState(() => _facing = selection.single),
        ),
        FilledButton(onPressed: _busy ? null : () => _run(_capture), child: const Text('Take a picture')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: _busy ? null : () => _run(() async => 'Permission: ${(await camera.permissionStatus).name}'),
              child: const Text('Check camera permission'),
            ),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _run(() async => 'Permission: ${(await camera.requestPermission()).name}'),
              child: const Text('Request camera permission'),
            ),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _run(
                      () async => await camera.openCameraSettings() ? 'Settings opened.' : 'Settings unavailable.',
                    ),
              child: const Text('Open camera settings'),
            ),
          ],
        ),
        Text(_busy ? 'Working…' : _status),
        if (_picture case final bytes?)
          Image.memory(bytes, height: 160, cacheHeight: 480, semanticLabel: 'Captured picture'),
      ],
    );
  }
}
