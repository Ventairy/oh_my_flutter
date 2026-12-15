import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  for (final status in DeviceCameraPermissionStatus.values) {
    test('when status is ${status.name}, it should identify a grant', () {
      expect(status.isGranted, status == DeviceCameraPermissionStatus.granted);
    });
    test('when status is ${status.name}, it should identify permanent denial', () {
      expect(status.isDeniedForever, status == DeviceCameraPermissionStatus.deniedForever);
    });
    test('when status is ${status.name}, it should indicate whether permission allows capture', () {
      expect(status.canTakePicture, ['granted', 'notRequired'].contains(status.name));
    });
  }
}
