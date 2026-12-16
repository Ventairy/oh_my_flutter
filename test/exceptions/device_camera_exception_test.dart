import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const error = DeviceCameraException(DeviceCameraExceptionReason.permissionDenied, cause: 'private');
  test('when described, it should show only the reason', () {
    expect(error.toString(), 'DeviceCameraException(reason: permissionDenied)');
  });
  test('when supplied a cause, it should retain it', () {
    expect(error.cause, 'private');
  });
}
