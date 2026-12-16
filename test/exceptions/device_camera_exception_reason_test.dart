import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  for (final reason in DeviceCameraExceptionReason.values) {
    test('when the reason is ${reason.name}, it should be available for recovery', () {
      expect(DeviceCameraException(reason).reason, reason);
    });
  }
}
