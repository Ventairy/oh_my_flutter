import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  for (final weight in [-0.1, 1.1, double.nan]) {
    test('when weight is $weight, it should reject the invalid sample', () {
      expect(
        () => ContinuousMotionProgress(elapsed: .zero, weightedElapsed: .zero, weight: weight),
        throwsAssertionError,
      );
    });
  }
}
