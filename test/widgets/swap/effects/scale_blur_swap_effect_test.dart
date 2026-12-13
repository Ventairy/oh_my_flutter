import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  Widget scene(int value) => Center(
    child: Swap(
      effect: const ScaleBlurSwapEffect(scale: 0.75),
      child: SizedBox.square(key: ValueKey(value), dimension: 48),
    ),
  );

  for (final (elapsed, scale) in [(0, 1.0), (150, 0.75), (300, 1.0)]) {
    testWidgets('when elapsed time is ${elapsed}ms, it should scale both children to $scale', (tester) async {
      await tester.pumpWidget(scene(1));
      await tester.pumpWidget(scene(2));
      await tester.pump(Duration(milliseconds: elapsed));
      expect(
        [
          for (final i in [1, 2])
            tester.renderObject<RenderBox>(find.byKey(ValueKey(i))).getTransformTo(null).storage[0],
        ],
        [scale, scale],
      );
    });
  }

  test('when scale is zero, it should reject the effect', () {
    expect(() => ScaleBlurSwapEffect(scale: 0), throwsAssertionError);
  });
  test('when blur is negative, it should reject the effect', () {
    expect(() => ScaleBlurSwapEffect(blur: -1), throwsAssertionError);
  });
  testWidgets('when duration is zero, it should reject playback', (tester) async {
    await tester.pumpWidget(
      const Swap(
        effect: ScaleBlurSwapEffect(duration: Duration.zero),
        child: SizedBox(),
      ),
    );
    expect(tester.takeException(), isAssertionError);
  });
}
