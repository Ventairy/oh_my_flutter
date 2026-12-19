import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  Widget scene(List<MotionEffect> effects) =>
      Motion.list(effects: effects, child: const SizedBox.square(dimension: 20));

  testWidgets('when a delayed effect is replaced after removal, it should discard its pending callback', (
    tester,
  ) async {
    final starts = <String>[];
    const kept = MotionEffect.fadeIn();
    await tester.pumpWidget(
      scene([
        kept,
        MotionEffect.pop(delay: const Duration(milliseconds: 100), onStart: () => starts.add('removed')),
      ]),
    );
    await tester.pumpWidget(scene([kept]));
    await tester.pumpWidget(scene([kept, MotionEffect.pop(onStart: () => starts.add('replacement'))]));
    await tester.pumpAndSettle();
    expect(starts, ['replacement']);
  });

  testWidgets('when a list grows mid-playback, it should preserve the existing deadline', (tester) async {
    final ends = <String>[];
    final kept = MotionEffect.fadeIn(onEnd: () => ends.add('first'));
    await tester.pumpWidget(scene([kept]));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(scene([kept, MotionEffect.pop(onEnd: () => ends.add('second'))]));
    await tester.pump(const Duration(milliseconds: 120));
    expect(ends, ['first']);
  });

  testWidgets('when a loop becomes a one-shot, it should start and complete the replacement once', (tester) async {
    final events = <String>[];
    await tester.pumpWidget(scene([MotionEffect.fadeIn(playback: .loop, onStart: () => events.add('loop'))]));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpWidget(
      scene([
        MotionEffect.fadeIn(onStart: () => events.add('start'), onEnd: () => events.add('end')),
      ]),
    );
    await tester.pumpAndSettle();
    expect(events, ['loop', 'start', 'end']);
  });
}
