import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when a float starts again after release, it should begin at its resting position', (tester) async {
    const key = Key('child');
    final movement = ContinuousMotionController(active: true);
    addTearDown(movement.dispose);
    await tester.pumpWidget(
      Motion.continuous(
        activation: .controlled(movement),
        effect: const .floating(distance: 20, period: Duration(seconds: 1), release: Duration(milliseconds: 100)),
        child: const SizedBox(key: key),
      ),
    );
    final origin = tester.getCenter(find.byKey(key));
    await tester.pump(const Duration(milliseconds: 250));
    final peak = tester.getCenter(find.byKey(key)) - origin;
    movement.stop();
    await tester.pump(const Duration(milliseconds: 100));
    movement.start();
    await tester.pump();
    expect((peak, tester.getCenter(find.byKey(key)) - origin), (const Offset(0, -20), Offset.zero));
  });
}
