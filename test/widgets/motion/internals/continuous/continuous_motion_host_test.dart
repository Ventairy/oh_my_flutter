import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '../../continuous/motion_probe.dart';

void main() {
  late ContinuousMotionController movement;
  setUp(() {
    movement = ContinuousMotionController();
    addTearDown(movement.dispose);
  });

  Widget scene({Key? key, ContinuousMotionEffect effect = const .floating()}) => Motion.continuous(
    key: key,
    activation: .controlled(movement),
    effect: effect,
    child: const SizedBox(),
  );

  testWidgets('when attaching after start, attack and stop, it should retain only sustained activation', (
    tester,
  ) async {
    movement.start();
    await tester.pumpWidget(scene(key: const ValueKey(1)));
    final started = tester.hasRunningAnimations;
    movement.attack();
    await tester.pumpWidget(scene(key: const ValueKey(2)));
    final attacked = tester.hasRunningAnimations;
    movement
      ..start()
      ..stop();
    await tester.pumpWidget(scene(key: const ValueKey(3)));
    expect((started, attacked, tester.hasRunningAnimations), (true, false, false));
  });

  testWidgets('when children share a controller, it should keep independent clocks and release subscriptions', (
    tester,
  ) async {
    late double slow;
    late double fast;
    final first = scene(
      key: const ValueKey(1),
      effect: .custom(MotionProbe(onSample: (value) => slow = value.weight)),
    );
    final second = scene(
      key: const ValueKey(2),
      effect: .custom(MotionProbe(attack: const Duration(milliseconds: 50), onSample: (value) => fast = value.weight)),
    );
    movement.start();
    await tester.pumpWidget(Stack(alignment: Alignment.center, children: [first, second]));
    await tester.pump(const Duration(milliseconds: 50));
    final snapshot = (slow, fast);
    await tester.pumpWidget(Stack(alignment: Alignment.center, children: [first]));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    movement.attack();
    expect((snapshot, slow, tester.hasRunningAnimations), ((0.5, 1), 1, false));
  });

  testWidgets('when stopped before a delayed start, it should cancel without ticking', (tester) async {
    movement.start();
    await tester.pumpWidget(scene(effect: const .floating(delay: Duration(milliseconds: 200))));
    final waiting = tester.hasRunningAnimations;
    movement.stop();
    await tester.pump(const Duration(milliseconds: 250));
    expect((waiting, tester.hasRunningAnimations), (false, false));
  });

  testWidgets('when attacks arrive during delay, it should preserve the first deadline', (tester) async {
    await tester.pumpWidget(scene(effect: const .floating(delay: Duration(milliseconds: 200))));
    movement.attack();
    await tester.pump(const Duration(milliseconds: 150));
    movement.attack();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('when ticker mode resumes, it should exclude the paused interval', (tester) async {
    late Duration elapsed;
    final child = scene(effect: .custom(MotionProbe(onSample: (value) => elapsed = value.elapsed)));
    movement.start();
    await tester.pumpWidget(TickerMode(enabled: true, child: child));
    await tester.pump(const Duration(milliseconds: 70));
    await tester.pumpWidget(TickerMode(enabled: false, child: child));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(TickerMode(enabled: true, child: child));
    await tester.pump(const Duration(milliseconds: 30));
    expect(elapsed, const Duration(milliseconds: 100));
  });

  for (final preference in ['disableAnimations', 'reduceMotion']) {
    testWidgets('when $preference is enabled, it should suppress attacks and resume sustained movement only', (
      tester,
    ) async {
      Widget withPreference(bool reduced) => MediaQuery(
        data: MediaQueryData(
          disableAnimations: reduced && preference == 'disableAnimations',
          reduceMotion: reduced && preference == 'reduceMotion',
        ),
        child: scene(),
      );
      await tester.pumpWidget(withPreference(true));
      movement.attack();
      await tester.pumpWidget(withPreference(false));
      final afterAttack = tester.hasRunningAnimations;
      movement.start();
      await tester.pumpWidget(withPreference(true));
      final suppressed = tester.hasRunningAnimations;
      await tester.pumpWidget(withPreference(false));
      expect((afterAttack, suppressed, tester.hasRunningAnimations), (false, false, true));
    });
  }

  testWidgets('when switching effect families, it should retain the child element', (tester) async {
    const key = Key('child');
    Widget changing(ContinuousMotionEffect effect) => Motion.continuous(
      effect: effect,
      child: const SizedBox(key: key),
    );
    await tester.pumpWidget(changing(const .floating()));
    final before = tester.element(find.byKey(key));
    await tester.pumpWidget(changing(const .rotate()));
    expect(tester.element(find.byKey(key)), same(before));
  });
}
