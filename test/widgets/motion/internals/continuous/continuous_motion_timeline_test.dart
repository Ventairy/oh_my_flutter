import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '../../continuous/motion_probe.dart';

void main() {
  late ContinuousMotionController movement;
  late ContinuousMotionProgress sample;

  setUp(() {
    movement = ContinuousMotionController();
    addTearDown(movement.dispose);
  });

  Future<void> mount(WidgetTester tester, {int attack = 60, int release = 540}) async {
    await tester.pumpWidget(
      Motion.continuous(
        activation: .controlled(movement),
        effect: .custom(
          MotionProbe(
            attack: Duration(milliseconds: attack),
            release: Duration(milliseconds: release),
            onSample: (value) => sample = value,
          ),
        ),
        child: const SizedBox(),
      ),
    );
  }

  testWidgets('when a single frame crosses the peak, it should integrate both slopes', (tester) async {
    await mount(tester);
    movement.attack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 330));
    expect(
      (sample.weight, sample.elapsed.inMicroseconds, sample.weightedElapsed.inMicroseconds),
      (0.5, 330000, 232500),
    );
  });

  testWidgets('when a frame crosses rest, it should exclude the idle remainder', (tester) async {
    await mount(tester);
    movement.attack();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      (
        sample.weight,
        sample.elapsed.inMilliseconds,
        sample.weightedElapsed.inMilliseconds,
        tester.hasRunningAnimations,
      ),
      (0, 600, 300, false),
    );
  });

  testWidgets('when attacked during rise, it should reach the original peak on time', (tester) async {
    await mount(tester);
    movement.attack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    movement.attack();
    await tester.pump(const Duration(milliseconds: 40));
    expect((sample.weight, sample.elapsed.inMilliseconds), (1, 60));
  });

  testWidgets('when attacked halfway through release, it should recover in half an attack', (tester) async {
    await mount(tester);
    movement.attack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 330));
    movement.attack();
    await tester.pump(const Duration(milliseconds: 15));
    final rising = sample.weight;
    await tester.pump(const Duration(milliseconds: 15));
    expect((rising, sample.weight, sample.elapsed.inMilliseconds), (0.75, 1, 360));
  });

  testWidgets('when attacked at full weight, it should immediately begin releasing', (tester) async {
    await mount(tester, attack: 80, release: 400);
    movement.start();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    movement.attack();
    await tester.pump(const Duration(milliseconds: 100));
    expect((sample.weight, movement.isActive), (0.75, false));
  });

  testWidgets('when stopped halfway up, it should fall for half the release time', (tester) async {
    await mount(tester, attack: 40, release: 160);
    movement.start();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    movement.stop();
    await tester.pump(const Duration(milliseconds: 80));
    expect((sample.weight, tester.hasRunningAnimations), (0, false));
  });

  testWidgets('when started during release, it should recover and hold', (tester) async {
    await mount(tester);
    movement.attack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 330));
    movement.start();
    await tester.pump(const Duration(seconds: 1));
    expect((sample.weight, sample.elapsed.inMilliseconds), (1, 1330));
  });

  testWidgets('when stopping immediately, it should drop the weight synchronously', (tester) async {
    await mount(tester);
    movement.start();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    movement.stop(immediately: true);
    expect((sample.weight, tester.hasRunningAnimations), (0, false));
  });

  testWidgets('when attack takes zero time, it should reach full strength immediately', (tester) async {
    await mount(tester, attack: 0);
    movement.attack();
    expect(sample.weight, 1);
  });

  testWidgets('when release takes zero time, it should stop at the peak', (tester) async {
    await mount(tester, release: 0);
    movement.attack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect((sample.weight, tester.hasRunningAnimations), (0, false));
  });

  testWidgets('when both durations are zero, it should leave no frame pending', (tester) async {
    await mount(tester, attack: 0, release: 0);
    movement.attack();
    expect((sample.weight, tester.binding.hasScheduledFrame), (0, false));
  });

  testWidgets('when the final frame lands exactly at rest, it should release the scheduler', (tester) async {
    await mount(tester);
    movement.attack();
    await tester.pump();
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect((sample.weight, tester.hasRunningAnimations), (0, false));
  });

  for (final interval in [8333, 16667, 41000]) {
    testWidgets('when frames are ${interval}us apart, it should integrate the same movement', (tester) async {
      await mount(tester);
      movement.attack();
      await tester.pump();
      for (var time = 0; time < 330000; time += interval) {
        await tester.pump(Duration(microseconds: (330000 - time).clamp(0, interval)));
      }
      expect(
        [sample.weight, sample.elapsed.inMicroseconds, sample.weightedElapsed.inMicroseconds],
        [closeTo(0.5, 1e-9), 330000, 232500],
      );
    });
  }
}
