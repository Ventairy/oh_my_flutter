import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when a delegate loops, it should repeat without completing the effect', (tester) async {
    const key = Key('moving child');
    var completions = 0;
    await tester.pumpWidget(
      Motion(
        effect: .custom(_Loop(onEnd: () => completions++)),
        child: const SizedBox(key: key),
      ),
    );
    final child = find.byKey(key);
    final origin = tester.getCenter(child);
    await tester.pump(const Duration(milliseconds: 50));
    final firstCycle = tester.getCenter(child) - origin;
    await tester.pump(const Duration(milliseconds: 200));
    expect((firstCycle.dx, (tester.getCenter(child) - origin).dx, completions), (10, 10, 0));
  });
}

class _Loop extends MotionEffectDelegate {
  const new({required super.onEnd}) : super(playback: .loop, duration: const Duration(milliseconds: 200));

  @override
  void apply(double progress, EffectTransform transform) {
    transform.translate(x: 20 * (1 - (progress * 2 - 1).abs()), y: 0);
  }
}
