import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const fade = CrossfadeSwapEffect();

  Widget child(int id) => ColoredBox(
    key: ValueKey(id),
    color: const Color(0xff336699),
    child: const SizedBox.square(dimension: 40),
  );

  Widget scene(int id, [SwapEffect effect = fade]) => Center(
    child: Swap(effect: effect, child: child(id)),
  );

  List<int?> alphas(WidgetTester tester) => [
    for (final layer in tester.layers.whereType<OpacityLayer>()) layer.alpha,
  ];

  test('when using defaults, it should fade linearly over 300 milliseconds', () {
    expect((fade.duration, fade.curve), (const Duration(milliseconds: 300), Curves.linear));
  });

  for (final (milliseconds, expected) in [
    (75, [191, 64]),
    (150, [128, 128]),
  ]) {
    testWidgets('when $milliseconds ms have elapsed, it should fade both children together', (tester) async {
      await tester.pumpWidget(scene(1));
      await tester.pumpWidget(scene(2));
      await tester.pump(Duration(milliseconds: milliseconds));
      expect(alphas(tester), expected);
    });
  }

  testWidgets('when halfway through a swap, it should keep both children sharp and at full size', (tester) async {
    await tester.pumpWidget(scene(1));
    await tester.pumpWidget(scene(2));
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      [
        tester.layers.whereType<ImageFilterLayer>().length,
        for (final id in [1, 2])
          tester.renderObject<RenderBox>(find.byKey(ValueKey(id))).getTransformTo(null).getMaxScaleOnAxis(),
      ],
      [0, 1.0, 1.0],
    );
  });

  const custom = CrossfadeSwapEffect(duration: Duration(milliseconds: 600), curve: Curves.decelerate);

  testWidgets('when timing is customized, it should apply the curve once over the supplied duration', (tester) async {
    await tester.pumpWidget(scene(1, custom));
    await tester.pumpWidget(scene(2, custom));
    await tester.pump(const Duration(milliseconds: 300));
    expect(alphas(tester), [64, 191]);
  });

  testWidgets('when driven externally, it should use the supplied progress directly', (tester) async {
    await tester.pumpWidget(
      Center(
        child: Swap.driven(
          progress: const AlwaysStoppedAnimation(.25),
          effect: custom,
          outgoing: child(1),
          incoming: child(2),
        ),
      ),
    );
    expect(alphas(tester), [191, 64]);
  });

  testWidgets('when the curve overshoots, it should clamp both fades to their endpoints', (tester) async {
    const effect = CrossfadeSwapEffect(curve: Curves.easeOutBack);
    await tester.pumpWidget(scene(1, effect));
    await tester.pumpWidget(scene(2, effect));
    await tester.pump(const Duration(milliseconds: 150));
    expect(alphas(tester), isEmpty);
  });

  testWidgets('when interrupted, it should fade the previous entrance from its current opacity', (tester) async {
    await tester.pumpWidget(scene(1));
    await tester.pumpWidget(scene(2));
    await tester.pump(const Duration(milliseconds: 75));
    await tester.pumpWidget(scene(3));
    await tester.pump(const Duration(milliseconds: 75));
    expect(alphas(tester), [128, 48, 64]);
  });
}
