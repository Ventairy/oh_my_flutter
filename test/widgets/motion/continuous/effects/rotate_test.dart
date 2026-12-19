import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const key = Key('rotor');
  late ContinuousMotionController movement;
  setUp(() {
    movement = ContinuousMotionController(active: true);
    addTearDown(movement.dispose);
  });

  Widget rotor(double speed) => Motion.continuous(
    activation: .controlled(movement),
    effect: .rotate(
      degreesPerSecond: speed,
      attack: const Duration(milliseconds: 200),
      release: const Duration(milliseconds: 400),
    ),
    child: const SizedBox(key: key),
  );

  double angle(WidgetTester tester) {
    final box = tester.renderObject<RenderBox>(find.byKey(key));
    final axis = box.localToGlobal(const Offset(100, 0)) - box.localToGlobal(Offset.zero);
    return math.atan2(axis.dy, axis.dx) * 180 / math.pi;
  }

  testWidgets('when spinning down, it should retain the angle until started again', (tester) async {
    await tester.pumpWidget(rotor(100));
    await tester.pump(const Duration(milliseconds: 200));
    final accelerated = angle(tester);
    movement.stop();
    await tester.pump(const Duration(milliseconds: 200));
    final slowing = angle(tester);
    await tester.pump(const Duration(milliseconds: 200));
    final idle = !tester.hasRunningAnimations;
    await tester.pump(const Duration(seconds: 1));
    final held = angle(tester);
    movement.start();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      [accelerated, slowing, held, idle, angle(tester)],
      [closeTo(10, 0.001), closeTo(25, 0.001), closeTo(30, 0.001), true, closeTo(40, 0.001)],
    );
  });

  testWidgets('when angular speed changes, it should apply the new speed only to future movement', (tester) async {
    await tester.pumpWidget(rotor(100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(rotor(-50));
    final changed = angle(tester);
    await tester.pump(const Duration(milliseconds: 200));
    expect([changed, angle(tester)], [closeTo(20, 0.001), closeTo(10, 0.001)]);
  });
}
