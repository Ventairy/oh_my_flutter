import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '../motion_probe.dart';

void main() {
  testWidgets('when a delegate delays its attack, it should measure movement from the end of the delay', (
    tester,
  ) async {
    late ContinuousMotionProgress sample;
    await tester.pumpWidget(
      Motion.continuous(
        effect: .custom(
          MotionProbe(
            delay: const Duration(milliseconds: 80),
            attack: const Duration(milliseconds: 160),
            onSample: (value) => sample = value,
          ),
        ),
        child: const SizedBox(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 40));
    expect((sample.weight, sample.elapsed.inMilliseconds, sample.weightedElapsed.inMilliseconds), (0.25, 40, 5));
  });
}
