import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter_example/examples/device_camera_example.dart';

part '_fake_device_camera.dart';

void main() {
  late _FakeDeviceCamera camera;

  Future<void> showExample(WidgetTester tester) async {
    camera = _FakeDeviceCamera();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DeviceCameraExample(camera: camera)),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump();
  }

  testWidgets('when front is selected, it should request the front camera', (tester) async {
    await showExample(tester);
    await tap(tester, 'Front');
    await tap(tester, 'Take a picture');
    expect(camera.capturedFacing, DeviceCameraFacing.front);
  });
  testWidgets('when a picture is captured, it should show the preview', (tester) async {
    await showExample(tester);
    await tap(tester, 'Take a picture');
    expect(find.byType(Image), findsOneWidget);
  });
  testWidgets('when capture is cancelled, it should preserve the previous preview', (tester) async {
    await showExample(tester);
    await tap(tester, 'Take a picture');
    camera.picture = null;
    await tap(tester, 'Take a picture');
    expect(find.byType(Image), findsOneWidget);
  });
  testWidgets('when permission is permanently denied, it should suggest settings', (tester) async {
    await showExample(tester);
    camera.denied = true;
    await tap(tester, 'Take a picture');
    expect(find.text('Check camera access in settings or device policy.'), findsOneWidget);
  });
  testWidgets('when checking access, it should show current permission', (tester) async {
    await showExample(tester);
    await tap(tester, 'Check camera permission');
    expect(find.text('Permission: notDetermined'), findsOneWidget);
  });
  testWidgets('when requesting access, it should show the new permission', (tester) async {
    await showExample(tester);
    await tap(tester, 'Request camera permission');
    expect(find.text('Permission: granted'), findsOneWidget);
  });
  testWidgets('when settings open, it should confirm navigation', (tester) async {
    await showExample(tester);
    await tap(tester, 'Open camera settings');
    expect(find.text('Settings opened.'), findsOneWidget);
  });
}
