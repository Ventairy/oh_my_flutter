import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when attacked during a swing, it should preserve position and restore strength', (tester) async {
    final movement = ContinuousMotionController();
    addTearDown(movement.dispose);
    const key = Key('child');
    Widget scene() => Motion.continuous(
      activation: .controlled(movement),
      effect: const .shake(
        offset: Offset(-10, 4),
        frequency: 2,
        attack: Duration.zero,
        release: Duration(milliseconds: 500),
      ),
      child: const SizedBox(key: key),
    );
    await tester.pumpWidget(scene());
    final origin = tester.getCenter(find.byKey(key));
    movement.attack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    final before = tester.getCenter(find.byKey(key)) - origin;
    movement.attack();
    await tester.pumpWidget(scene());
    final boosted = tester.getCenter(find.byKey(key)) - origin;
    await tester.pumpAndSettle();
    expect(
      [before, boosted, tester.getCenter(find.byKey(key)) - origin],
      [const Offset(-7.5, 3), const Offset(-10, 4), Offset.zero],
    );
  });

  testWidgets('when using default feedback, it should oscillate at six hertz and settle in 300 ms', (tester) async {
    final movement = ContinuousMotionController();
    addTearDown(movement.dispose);
    const key = Key('child');
    await tester.pumpWidget(
      Motion.continuous(
        activation: .controlled(movement),
        effect: const .shake(offset: Offset(10, 0)),
        child: const SizedBox(key: key),
      ),
    );
    final origin = tester.getCenter(find.byKey(key));
    movement.attack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    final peak = tester.getCenter(find.byKey(key)) - origin;
    await tester.pump(const Duration(milliseconds: 175));
    expect((peak.dx, tester.hasRunningAnimations), (-7, false));
  });
}
