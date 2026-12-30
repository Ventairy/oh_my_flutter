import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when a retry is canceled, it should describe the cancellation', () {
    expect(const RetryCanceledException().toString(), 'The retry operation was canceled.');
  });
}
