import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when the condition changes, it should run until the condition becomes false', (tester) async {
    Widget scene(bool active) => Motion.continuous(
      activation: .when(active),
      effect: const .floating(release: .zero),
      child: const SizedBox(),
    );
    await tester.pumpWidget(scene(false));
    final initial = tester.hasRunningAnimations;
    await tester.pumpWidget(scene(true));
    final playing = tester.hasRunningAnimations;
    await tester.pumpWidget(scene(false));
    expect((initial, playing, tester.hasRunningAnimations), (false, true, false));
  });

  testWidgets('when switching controllers, it should detach the previous one', (tester) async {
    final first = ContinuousMotionController(active: true);
    final second = ContinuousMotionController();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    Widget scene(ContinuousMotionController movement) => Motion.continuous(
      activation: .controlled(movement),
      effect: const .floating(release: .zero),
      child: const SizedBox(),
    );
    await tester.pumpWidget(scene(first));
    final running = tester.hasRunningAnimations;
    await tester.pumpWidget(scene(second));
    first.attack();
    expect((running, tester.hasRunningAnimations), (true, false));
  });
}
