import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '../../continuous/motion_probe.dart';

void main() {
  testWidgets('when start follows an attack in the same frame, it should sustain movement past the release', (
    tester,
  ) async {
    final movement = ContinuousMotionController();
    addTearDown(movement.dispose);
    late double weight;
    await tester.pumpWidget(
      Motion.continuous(
        activation: .controlled(movement),
        effect: .custom(MotionProbe(onSample: (sample) => weight = sample.weight)),
        child: const SizedBox(),
      ),
    );
    movement
      ..attack()
      ..start();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(weight, 1);
  });
}
