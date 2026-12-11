import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  for (final status in AppTrackingTransparencyStatus.values) {
    test('when the status is ${status.name}, it should indicate whether tracking is authorized', () {
      expect(status.isAuthorized, status == AppTrackingTransparencyStatus.authorized);
    });
  }
}
