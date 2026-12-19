import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when a continuous effect stops, it should keep producing frames until the timed effect finishes', (
    tester,
  ) async {
    final movement = ContinuousMotionController(active: true);
    addTearDown(movement.dispose);
    var completed = false;
    await tester.pumpWidget(
      Motion.continuous(
        activation: .controlled(movement),
        effect: const .rotate(),
        child: Motion(
          effect: .fadeIn(duration: const Duration(milliseconds: 240), onEnd: () => completed = true),
          child: const SizedBox(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 80));
    movement.stop(immediately: true);
    await tester.pump(const Duration(milliseconds: 80));
    final stillPlaying = tester.hasRunningAnimations;
    await tester.pump(const Duration(milliseconds: 80));
    expect((stillPlaying, completed, tester.hasRunningAnimations), (true, true, false));
  });
}
