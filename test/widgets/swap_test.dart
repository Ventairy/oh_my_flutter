import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  Widget scene(
    String label, {
    SwapEffect effect = const _Slide(),
    bool reduce = false,
    bool tick = true,
    Widget? child,
  }) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: TickerMode(
      enabled: tick,
      child: Center(
        child: Swap(
          effect: effect,
          child: child ?? SizedBox(key: ValueKey(label), width: label == 'A' ? 60 : 30, height: 30),
        ),
      ),
    ),
  );

  const a = ValueKey('A');
  const b = ValueKey('B');
  const step = Duration(milliseconds: 75);
  double offset(WidgetTester tester, Finder finder) =>
      tester.getCenter(finder).dx - tester.getCenter(find.byType(Swap)).dx;

  testWidgets('when first mounted, it should show the child at rest', (tester) async {
    await tester.pumpWidget(scene('A'));
    expect(offset(tester, find.byKey(a)), 0);
  });

  testWidgets('when configuration changes under one key, it should update in place', (tester) async {
    await tester.pumpWidget(scene('A'));
    await tester.pumpWidget(scene('A', child: const SizedBox(key: a, width: 100)));
    expect(tester.getSize(find.byKey(a)).width, 100);
  });

  testWidgets('when only the effect changes, it should stay at rest', (tester) async {
    await tester.pumpWidget(scene('A'));
    await tester.pumpWidget(scene('A', effect: const ScaleBlurSwapEffect()));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('when an unkeyed type changes, it should animate both children', (tester) async {
    await tester.pumpWidget(scene('A', child: const SizedBox()));
    await tester.pumpWidget(scene('A', child: const Placeholder()));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('when keys change, it should use the new size immediately', (tester) async {
    await tester.pumpWidget(scene('A'));
    await tester.pumpWidget(scene('B'));
    expect(tester.getSize(find.byType(Swap)), const Size(30, 30));
  });

  testWidgets('when an exchange completes, it should unmount the old child', (tester) async {
    await tester.pumpWidget(scene('A'));
    await tester.pumpWidget(scene('B'));
    await tester.pumpAndSettle();
    expect(find.byKey(a, skipOffstage: false), findsNothing);
  });

  for (final next in ['A', 'C']) {
    testWidgets('when A to B is interrupted by $next, it should exit B from its partial entrance', (tester) async {
      await tester.pumpWidget(scene('A'));
      await tester.pumpWidget(scene('B'));
      await tester.pump(step);
      await tester.pumpWidget(scene(next));
      await tester.pump(step);
      expect(
        [
          offset(tester, find.byKey(a).first),
          offset(tester, find.byKey(b)),
          offset(tester, find.byKey(ValueKey(next)).last),
        ],
        [-20, 50, 60],
      );
    });
  }

  testWidgets('when earlier exits complete, it should keep the more recent exit alive', (tester) async {
    await tester.pumpWidget(scene('A'));
    await tester.pumpWidget(scene('B'));
    await tester.pump(step);
    await tester.pumpWidget(scene('A'));
    await tester.pump(const Duration(milliseconds: 226));
    expect([find.byKey(a).evaluate().length, find.byKey(b).evaluate().length], [1, 1]);
  });

  testWidgets('when motion is disabled mid-exchange, it should keep only the target', (tester) async {
    await tester.pumpWidget(scene('A'));
    await tester.pumpWidget(scene('B'));
    await tester.pumpWidget(scene('B', reduce: true));
    expect(find.byKey(a), findsNothing);
  });

  testWidgets('when tickers are disabled, it should replace immediately', (tester) async {
    await tester.pumpWidget(scene('A', tick: false));
    await tester.pumpWidget(scene('B', tick: false));
    expect(find.byKey(a), findsNothing);
  });

  testWidgets('when disposed during a swap, it should release every ticker', (tester) async {
    await tester.pumpWidget(scene('A'));
    await tester.pumpWidget(scene('B'));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('when a frame advances, it should avoid building either child again', (tester) async {
    var builds = 0;
    Widget counted(Key key) => Builder(
      key: key,
      builder: (_) {
        builds++;
        return const SizedBox();
      },
    );
    await tester.pumpWidget(scene('A', child: counted(a)));
    await tester.pumpWidget(scene('B', child: counted(b)));
    final before = builds;
    await tester.pump(step);
    expect(builds, before);
  });

  testWidgets('when a stateful entrance settles, it should preserve the same element', (tester) async {
    await tester.pumpWidget(scene('A'));
    await tester.pumpWidget(
      scene(
        'B',
        child: StatefulBuilder(key: b, builder: (_, _) => const SizedBox()),
      ),
    );
    final state = tester.state(find.byKey(b));
    await tester.pumpAndSettle();
    expect(tester.state(find.byKey(b)), same(state));
  });

  testWidgets('when a replacement is tapped, it should only activate the new content', (tester) async {
    final taps = <String>[];
    Widget button(String name) => GestureDetector(
      key: ValueKey(name),
      onTap: () => taps.add(name),
      behavior: HitTestBehavior.opaque,
      child: const SizedBox.square(dimension: 60),
    );
    await tester.pumpWidget(scene('A', child: button('A')));
    await tester.pumpWidget(scene('B', child: button('B'), effect: const ScaleBlurSwapEffect()));
    await tester.pump(step);
    await tester.tap(find.byKey(b));
    expect(taps, ['B']);
  });

  testWidgets('when a child leaves, it should be excluded from semantics', (tester) async {
    await tester.pumpWidget(
      scene(
        'A',
        child: Semantics(label: 'old', textDirection: TextDirection.ltr, child: const SizedBox.square(dimension: 60)),
      ),
    );
    await tester.pumpWidget(scene('B'));
    expect(find.semantics.byLabel('old'), findsNothing);
  });

  testWidgets('when a child leaves, it should be unable to acquire focus', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      scene(
        'A',
        child: Focus(focusNode: node, child: const SizedBox()),
      ),
    );
    await tester.pumpWidget(scene('B'));
    expect(node.canRequestFocus, isFalse);
  });
}

class _Slide extends SwapEffect {
  const new();

  @override
  void applyIncoming(double progress, EffectTransform transform) {
    transform.translate(x: 80 * (1 - progress), y: 0);
  }

  @override
  void applyOutgoing(double progress, EffectTransform transform) {
    transform.translate(x: -40 * progress, y: 0);
  }
}
