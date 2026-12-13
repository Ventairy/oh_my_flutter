import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const a = ValueKey('a');
  const b = ValueKey('b');
  Widget scene(Animation<double> progress) => Center(
    child: Swap.driven(
      progress: progress,
      effect: const _Slide(),
      outgoing: const SizedBox.square(key: a, dimension: 80),
      incoming: const SizedBox.square(key: b, dimension: 40),
    ),
  );

  (double, double) centers(WidgetTester tester) =>
      (tester.getCenter(find.byKey(a)).dx, tester.getCenter(find.byKey(b)).dx);

  testWidgets('when scrubbed both ways, it should apply the supplied progress exactly once', (tester) async {
    final clock = AnimationController(vsync: tester, value: 0.25);
    addTearDown(clock.dispose);
    await tester.pumpWidget(scene(clock));
    final start = centers(tester);
    clock.value = 1;
    await tester.pump();
    final end = centers(tester);
    clock.value = 0;
    await tester.pump();
    expect([start, end, centers(tester)], [(390.0, 430.0), (360.0, 400.0), (400.0, 440.0)]);
  });

  testWidgets('when held, it should keep progress and size to the incoming child', (tester) async {
    await tester.pumpWidget(scene(const AlwaysStoppedAnimation(0.5)));
    await tester.pump(const Duration(seconds: 2));
    expect(
      (centers(tester), tester.getSize(find.byType(Swap)), tester.hasRunningAnimations),
      ((380.0, 420.0), const Size.square(40), false),
    );
  });

  testWidgets('when progress changes, it should keep both children mounted without rebuilding them', (tester) async {
    final clock = AnimationController(vsync: tester);
    addTearDown(clock.dispose);
    var builds = 0;
    Widget counted() => Builder(
      builder: (_) {
        builds++;
        return const SizedBox.square(dimension: 40);
      },
    );
    await tester.pumpWidget(
      Swap.driven(
        progress: clock,
        effect: const BlurSwapEffect(blur: 14),
        outgoing: counted(),
        incoming: counted(),
      ),
    );
    for (final value in [0.25, 1.0, 0.5, 0.0]) {
      clock.value = value;
      await tester.pump();
    }
    expect(builds, 2);
  });

  testWidgets('when progress is replaced, it should stop listening to the old animation', (tester) async {
    final clock = AnimationController(vsync: tester);
    addTearDown(clock.dispose);
    await tester.pumpWidget(scene(clock));
    await tester.pumpWidget(scene(const AlwaysStoppedAnimation(0.5)));
    clock.value = 1;
    await tester.pump();
    expect(centers(tester), (380.0, 420.0));
  });

  testWidgets('when switching playback modes, it should release the automatic exchange', (tester) async {
    Widget automatic(Key key) => Swap(
      effect: const BlurSwapEffect(),
      child: SizedBox(key: key),
    );
    await tester.pumpWidget(Center(child: automatic(a)));
    await tester.pumpWidget(Center(child: automatic(b)));
    await tester.pumpWidget(scene(const AlwaysStoppedAnimation(0.5)));
    await tester.pumpWidget(Center(child: automatic(b)));
    await tester.pump();
    expect((tester.hasRunningAnimations, find.byKey(a).evaluate().length), (false, 0));
  });
}

class _Slide extends SwapEffect {
  const new() : super(curve: Curves.easeInQuad);

  @override
  void applyIncoming(double progress, EffectTransform transform) => transform.translate(x: 40 * (1 - progress), y: 0);

  @override
  void applyOutgoing(double progress, EffectTransform transform) => transform.translate(x: -40 * progress, y: 0);
}
