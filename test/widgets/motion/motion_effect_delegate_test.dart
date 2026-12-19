import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when a delegate specifies a delay and curve, it should apply them throughout playback', (tester) async {
    const childKey = Key('slide');
    final events = <String>[];
    await tester.pumpWidget(
      Center(
        child: Motion(
          effect: .custom(_Slide(onStart: () => events.add('start'), onEnd: () => events.add('end'))),
          child: const SizedBox.square(key: childKey, dimension: 20),
        ),
      ),
    );
    final child = find.byKey(childKey);
    final origin = tester.getCenter(child);
    await tester.pump(const Duration(milliseconds: 99));
    final waiting = (tester.getCenter(child) - origin, events.join(','));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 100));
    final halfway = (tester.getCenter(child) - origin, events.join(','));
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      [waiting, halfway, (tester.getCenter(child) - origin, events.join(','))],
      [(Offset.zero, ''), (const Offset(30, 0), 'start'), (const Offset(40, 0), 'start,end')],
    );
  });
}

class _Slide extends MotionEffectDelegate {
  const new({required super.onStart, required super.onEnd})
    : super(
        delay: const Duration(milliseconds: 100),
        duration: const Duration(milliseconds: 200),
        curve: Curves.decelerate,
      );

  @override
  void apply(double progress, EffectTransform transform) {
    transform.translate(x: 40 * progress, y: 0);
  }
}
