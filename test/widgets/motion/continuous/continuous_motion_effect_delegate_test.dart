import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when a custom effect can move outside the child, it should reserve its declared bounds', (tester) async {
    const key = Key('custom');
    await tester.pumpWidget(
      const Center(
        child: Motion.continuous(
          key: key,
          effect: .custom(_SlidingEffect()),
          child: SizedBox.square(dimension: 20),
        ),
      ),
    );
    final box = tester.renderObject<RenderBox>(find.byKey(key));
    expect(box.paintBounds.contains(const Offset(59, 10)), isTrue);
  });
}

class _SlidingEffect extends ContinuousMotionEffectDelegate {
  const new() : super(attack: const Duration(milliseconds: 120), release: const Duration(milliseconds: 300));

  @override
  EffectBounds get bounds => const EffectBounds(maximumOffset: Offset(40, 0));

  @override
  void apply(ContinuousMotionProgress progress, EffectTransform transform) {
    transform.translate(x: 40 * progress.weight, y: 0);
  }
}
