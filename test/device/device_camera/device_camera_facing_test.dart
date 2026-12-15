import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when facing front, it should identify the selfie camera', () {
    expect(DeviceCameraFacing.front.isFront, isTrue);
  });

  test('when facing back, it should exclude the selfie camera', () {
    expect(DeviceCameraFacing.back.isFront, isFalse);
  });
}
