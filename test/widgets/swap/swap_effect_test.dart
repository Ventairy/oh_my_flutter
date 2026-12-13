import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '../motion/effects/disintegrate/disintegrate_test_harness.dart';

void main() {
  Widget scene(int value, SwapEffect effect) => Center(
    child: Swap(
      effect: effect,
      child: ColoredBox(
        key: ValueKey(value),
        color: const Color(0xFF004466),
        child: const SizedBox.square(dimension: 48),
      ),
    ),
  );

  testWidgets('when the curve is nonlinear, it should ease both sides exactly once', (tester) async {
    const effect = _Move(curve: Curves.easeInQuad);
    await tester.pumpWidget(scene(1, effect));
    await tester.pumpWidget(scene(2, effect));
    await tester.pump(const Duration(milliseconds: 150));
    final progress = Curves.easeInQuad.transform(0.5);
    expect(
      [
        for (final i in [1, 2]) tester.getCenter(find.byKey(ValueKey(i))).dx,
      ],
      [400 - 40 * progress, 400 + 40 * (1 - progress)],
    );
  });

  testWidgets('when the entrance is delayed, it should hold while the exit moves', (tester) async {
    const effect = _Move(delayed: true);
    await tester.pumpWidget(scene(1, effect));
    await tester.pumpWidget(scene(2, effect));
    await tester.pump(const Duration(milliseconds: 75));
    expect(
      [
        for (final i in [1, 2]) tester.getCenter(find.byKey(ValueKey(i))).dx,
      ],
      [390, 440],
    );
  });

  testWidgets('when bounds differ, it should reserve each declared range independently', (tester) async {
    const effect = _Move();
    await tester.pumpWidget(scene(1, effect));
    await tester.pumpWidget(scene(2, effect));
    final boxes = tester.renderObjectList<RenderBox>(
      find.descendant(
        of: find.byType(Swap),
        matching: find.byWidgetPredicate((w) => w is SingleChildRenderObjectWidget),
      ),
    );
    expect(boxes.map((box) => box.paintBounds.width).where((w) => w > 48), containsAll([248.0, 448.0]));
  });

  for (final incoming in [false, true]) {
    testWidgets(
      'when disintegration is on the ${incoming ? "incoming" : "outgoing"} side, it should prepare only that child',
      (tester) async {
        final harness = DisintegrateTestHarness(tester);
        final effect = _Breakup(incoming: incoming);
        await tester.pumpWidget(scene(1, effect));
        await tester.pumpWidget(scene(2, effect));
        await harness.prepare();
        await tester.pump(const Duration(milliseconds: 90));
        expect(find.byKey(const ValueKey('motion_render_surface')), findsOneWidget);
      },
    );
  }

  testWidgets('when particles are entering, it should keep their visible frame as the exit starts', (tester) async {
    final harness = DisintegrateTestHarness(tester);
    const effect = _Breakup(incoming: true);
    await tester.pumpWidget(scene(1, effect));
    await tester.pumpWidget(scene(2, effect));
    await harness.prepare();
    await tester.pump(const Duration(milliseconds: 90));
    final surface = find.byKey(const ValueKey('motion_render_surface'));
    final frame = tester.element(surface);
    await tester.pumpWidget(scene(3, const _Move()));
    expect(tester.element(surface), same(frame));
  });

  testWidgets('when interrupted during capture, it should settle on the latest child', (tester) async {
    final harness = DisintegrateTestHarness(tester);
    const effect = _Breakup(incoming: true);
    await tester.pumpWidget(scene(1, effect));
    await tester.pumpWidget(scene(2, effect));
    await tester.pumpWidget(scene(3, effect));
    await harness.prepare();
    await tester.pumpAndSettle();
    expect(tester.widgetList<ColoredBox>(find.byType(ColoredBox)).map((w) => w.key), [const ValueKey(3)]);
  });
}

class _Move extends SwapEffect {
  const new({super.curve, this.delayed = false});
  final bool delayed;

  @override
  EffectBounds get incomingBounds => const EffectBounds(maximumOffset: Offset(100, 0));

  @override
  EffectBounds get outgoingBounds => const EffectBounds(minimumOffset: Offset(-200, 0));

  @override
  void applyIncoming(double progress, EffectTransform transform) {
    final t = delayed ? const Interval(0.5, 1).transform(progress) : progress;
    transform.translate(x: 40 * (1 - t), y: 0);
  }

  @override
  void applyOutgoing(double progress, EffectTransform transform) {
    transform.translate(x: -40 * progress, y: 0);
  }
}

class _Breakup extends SwapEffect {
  const new({required this.incoming});
  final bool incoming;

  @override
  void applyIncoming(double progress, EffectTransform transform) {
    if (incoming) {
      transform.disintegrate(progress: 1 - progress, direction: const Offset(0, 1));
    } else {
      transform.fade(progress);
    }
  }

  @override
  void applyOutgoing(double progress, EffectTransform transform) {
    if (incoming) {
      transform.fade(1 - progress);
    } else {
      transform.disintegrate(progress: progress, direction: const Offset(1, 0));
    }
  }
}
