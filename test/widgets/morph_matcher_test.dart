import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  Widget visual(List<MorphTarget> targets, {VoidCallback? onStart}) => Center(
    child: Morph(targets: targets, onStart: onStart, child: const SizedBox.square(dimension: 48)),
  );

  PageRoute<void> route(Widget child) => PageRouteBuilder<void>(
    transitionDuration: const Duration(seconds: 1),
    reverseTransitionDuration: const Duration(seconds: 1),
    pageBuilder: (_, _, _) => Scaffold(body: child),
  );

  Future<NavigatorState> mount(WidgetTester tester, Widget child) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: key,
        navigatorObservers: [MorphNavigatorObserver()],
        home: Scaffold(body: child),
      ),
    );
    await tester.pumpAndSettle();
    return key.currentState!;
  }

  Future<void> advance(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  for (final aligned in [true, false]) {
    testWidgets(
      'when the endpoints are ${aligned ? 'aligned' : 'offset'}, it should fly the ${aligned ? 'stationary' : 'fallback'} target',
      (tester) async {
        final primary = MorphTarget(
          tag: 'stationary',
          shouldMorph: (context) => context.source.bounds == context.destination.bounds,
        );
        final fallback = MorphTarget(tag: 'moving');
        var starts = 0;
        final navigator = await mount(tester, visual([primary, fallback], onStart: () => starts++));
        navigator.push(
          route(
            Padding(
              padding: EdgeInsets.only(left: aligned ? 0 : 20),
              child: visual([primary, fallback]),
            ),
          ),
        );
        await advance(tester);
        final selected = aligned ? primary : fallback;
        final unused = aligned ? fallback : primary;
        expect(
          (starts, selected.status.value, unused.status.value),
          (1, MorphTagStatus.flying, MorphTagStatus.unmatched),
        );
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('when the measured match throws, it should report the error and try the next target', (tester) async {
    final error = StateError('invalid bounds');
    final primary = MorphTarget(tag: 'stationary', shouldMorph: (_) => throw error);
    final fallback = MorphTarget(tag: 'moving');
    final navigator = await mount(tester, visual([primary, fallback]));
    navigator.push(route(visual([primary, fallback])));
    await advance(tester);
    expect((tester.takeException(), fallback.status.value), (error, MorphTagStatus.flying));
    await tester.pumpAndSettle();
  });

  testWidgets('when a measured pair rejects the push, it should still be eligible for the pop', (tester) async {
    final target = MorphTarget(
      tag: 'return only',
      shouldMorph: (context) => context.source.bounds.left > context.destination.bounds.left,
    );
    var starts = 0;
    final navigator = await mount(tester, visual([target], onStart: () => starts++));
    navigator.push(
      route(
        Padding(
          padding: const EdgeInsets.only(left: 20),
          child: visual([target], onStart: () => starts++),
        ),
      ),
    );
    await advance(tester);
    final opening = (starts, target.status.value);
    await tester.pumpAndSettle();
    navigator.pop();
    await advance(tester);
    final closing = (starts, target.status.value);
    expect((opening, closing), ((0, MorphTagStatus.unmatched), (1, MorphTagStatus.flying)));
    await tester.pumpAndSettle();
  });

  testWidgets('when an appearance changes on the same page, it should apply the same check', (tester) async {
    final events = <String>[];
    final target = MorphTarget(
      tag: 'local',
      shouldMorph: (_) {
        events.add('local check');
        return false;
      },
    );
    final incoming = ValueNotifier<Widget>(const SizedBox.shrink());
    addTearDown(incoming.dispose);
    await mount(
      tester,
      Stack(
        children: [
          visual([target], onStart: () => events.add('start')),
          ValueListenableBuilder<Widget>(valueListenable: incoming, builder: (_, child, _) => child),
        ],
      ),
    );
    incoming.value = visual([target]);
    await tester.pumpAndSettle();
    expect(events, ['local check']);
  });
}
