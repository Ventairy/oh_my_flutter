import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when no callback is supplied, it should reject the configuration', () {
    expect(() => VisibilityListener(child: const SizedBox()), throwsAssertionError);
  });

  testWidgets('when rebuilt while visible, it should report only the initial appearance', (tester) async {
    final events = <String>[];
    for (final label in ['first', 'second']) {
      await tester.pumpWidget(VisibilityListener(onAppear: () => events.add(label), child: const SizedBox()));
    }
    expect(events, ['first']);
  });

  testWidgets('when removed, it should leave cleanup to the owner', (tester) async {
    var calls = 0;
    await tester.pumpWidget(VisibilityListener(onDisappear: () => calls++, child: const SizedBox()));
    await tester.pumpWidget(const SizedBox());
    expect(calls, 0);
  });

  testWidgets('when kept offstage, it should report only changes after becoming visible', (tester) async {
    final events = <bool>[];
    for (final hidden in [true, false, true, true, false]) {
      await tester.pumpWidget(
        Offstage(
          offstage: hidden,
          child: VisibilityListener(
            onAppear: () => events.add(true),
            onDisappear: () => events.add(false),
            child: const SizedBox.square(dimension: 40),
          ),
        ),
      );
    }
    expect(events, [true, false, true]);
  });

  testWidgets('when a retained child scrolls, it should count even one pixel of overlap', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final events = <double>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: Center(
          child: SizedBox.square(
            dimension: 100,
            child: SingleChildScrollView(
              controller: controller,
              child: Column(
                children: [
                  const SizedBox(height: 100),
                  RepaintBoundary(
                    child: VisibilityListener(
                      onAppear: () => events.add(controller.offset),
                      onDisappear: () => events.add(-controller.offset),
                      child: const SizedBox.square(dimension: 40),
                    ),
                  ),
                  const SizedBox(height: 200),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    for (final offset in [1.0, 70.0, 139.0, 140.0, 150.0, 100.0]) {
      controller.jumpTo(offset);
      await tester.pump();
    }
    expect(events, [1, -140, 100]);
  });

  testWidgets('when the child crosses the view edge, it should allow a disappearance-only listener', (tester) async {
    var calls = 0;
    for (final x in [0.0, 800.0]) {
      await tester.pumpWidget(
        Transform.translate(
          offset: Offset(x, 0),
          child: VisibilityListener(onDisappear: () => calls++, child: const SizedBox()),
        ),
      );
    }
    expect(calls, 1);
  });

  testWidgets('when the child has no area, it should wait for a positive size', (tester) async {
    final events = <double>[];
    for (final size in [0.0, 10.0, 0.0]) {
      await tester.pumpWidget(
        Center(
          child: VisibilityListener(
            onAppear: () => events.add(size),
            onDisappear: () => events.add(size),
            child: SizedBox.square(dimension: size),
          ),
        ),
      );
    }
    expect(events, [10, 0]);
  });

  testWidgets('when cached by a lazy list, it should disappear and return without remounting', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final events = <double>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: ListView(
          controller: controller,
          children: [
            VisibilityListener(
              onAppear: () => events.add(controller.offset),
              onDisappear: () => events.add(-controller.offset),
              child: const SizedBox(height: 40),
            ),
            const SizedBox(height: 1000),
          ],
        ),
      ),
    );
    for (final offset in [39.0, 40.0, 65.0, 20.0, 40.0, 20.0]) {
      controller.jumpTo(offset);
      await tester.pump();
    }
    expect(events, [0, -40, 20, -40, 20]);
  });

  testWidgets('when nested clips exclude different parts, it should require a shared visible area', (tester) async {
    final events = <double>[];
    for (final x in [50.0, 49.0, 51.0]) {
      await tester.pumpWidget(
        Center(
          child: SizedBox.square(
            dimension: 50,
            child: ClipRect(
              child: Transform.translate(
                offset: Offset(x, 0),
                child: ClipRect(
                  child: Transform.translate(
                    offset: const Offset(-25, 0),
                    child: VisibilityListener(
                      onAppear: () => events.add(x),
                      onDisappear: () => events.add(x),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    expect(events, [49, 51]);
  });

  for (final axis in Axis.values) {
    testWidgets('when retained tiles scroll along ${axis.name}, it should report every crossed edge once', (
      tester,
    ) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      const count = 128;
      final events = List.generate(count, (_) => <(double, bool)>[]);
      final expected = List.generate(count, (_) => <(double, bool)>[]);
      final vertical = axis == Axis.vertical;
      const extent = 16.0;
      const window = 64.0;
      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Center(
            child: SizedBox.square(
              dimension: window,
              child: SingleChildScrollView(
                controller: scrollController,
                scrollDirection: axis,
                child: RepaintBoundary(
                  child: Flex(
                    direction: axis,
                    children: [
                      for (var i = 0; i < count; i++)
                        Padding(
                          padding: EdgeInsets.only(left: vertical ? 0 : 2, top: vertical ? 2 : 0),
                          child: VisibilityListener(
                            onAppear: () => events[i].add((scrollController.offset, true)),
                            onDisappear: () => events[i].add((scrollController.offset, false)),
                            child: const SizedBox.square(dimension: 14),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final visible = List.filled(count, false);
      for (final offset in [0.0, 1.5, 2.0, 2.25, 15.5, 16.0, 64.0, 1200.0, 1120.0, 1984.0, 0.0]) {
        if (scrollController.offset != offset) {
          scrollController.jumpTo(offset);
          await tester.pump();
        }
        for (var i = 0; i < count; i++) {
          final inside = i * extent + 2 < offset + window && (i + 1) * extent > offset;
          if (inside == visible[i]) continue;
          visible[i] = inside;
          expected[i].add((offset, inside));
        }
      }

      expect(events, expected);
    });
  }

  testWidgets('when siblings are reordered and removed, it should keep each callback with its own child', (
    tester,
  ) async {
    final events = <String>[];
    for (final ids in [
      [1, 2, 3],
      [3, 2],
      [2, 3],
      [2, 4, 3],
    ]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Center(
            child: SizedBox.square(
              dimension: 40,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final id in ids)
                      VisibilityListener(
                        key: ValueKey(id),
                        onAppear: () => events.add('+$id'),
                        onDisappear: () => events.add('-$id'),
                        child: const SizedBox.square(dimension: 40),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    expect(events, ['+1', '+3', '-3', '+2']);
  });

  testWidgets('when an overflowing stack starts clipping, it should stop reporting the clipped child as visible', (
    tester,
  ) async {
    final events = <bool>[];
    for (final clip in [Clip.none, Clip.hardEdge, Clip.none]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Center(
            child: SizedBox.square(
              dimension: 40,
              child: Stack(
                clipBehavior: clip,
                children: [
                  Positioned(
                    top: 40,
                    left: 0,
                    child: VisibilityListener(
                      onAppear: () => events.add(true),
                      onDisappear: () => events.add(false),
                      child: const SizedBox.square(dimension: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    expect(events, [true, false, true]);
  });

  testWidgets('when a retained subtree is reparented, it should follow the new clip without replaying appearance', (
    tester,
  ) async {
    final events = <bool>[];
    final key = GlobalKey();
    for (final x in [0.0, 10.0, 40.0, 39.0]) {
      await tester.pumpWidget(
        Center(
          child: SizedBox.square(
            dimension: 40,
            child: ClipRect(
              child: Transform.translate(
                key: ValueKey(x),
                offset: Offset(x, 0),
                child: RepaintBoundary(
                  key: key,
                  child: VisibilityListener(
                    onAppear: () => events.add(true),
                    onDisappear: () => events.add(false),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    expect(events, [true, false, true]);
  });

  testWidgets('when an ancestor changes scale, it should apply the clip after transforming the child', (tester) async {
    final events = <bool>[];
    for (final scale in [0.5, 1.0, 0.0, 0.75]) {
      await tester.pumpWidget(
        Center(
          child: SizedBox.square(
            dimension: 40,
            child: ClipRect(
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.topLeft,
                child: Transform.translate(
                  offset: const Offset(40, 0),
                  child: RepaintBoundary(
                    child: VisibilityListener(
                      onAppear: () => events.add(true),
                      onDisappear: () => events.add(false),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    expect(events, [true, false, true]);
  });

  testWidgets('when a callback throws, it should report the error and still notify the next child', (tester) async {
    final error = StateError('first listener failed');
    var called = false;
    await tester.pumpWidget(
      Column(
        children: [
          VisibilityListener(onAppear: () => throw error, child: const SizedBox.square(dimension: 24)),
          VisibilityListener(onAppear: () => called = true, child: const SizedBox.square(dimension: 24)),
        ],
      ),
    );
    expect((tester.takeException(), called), (error, true));
  });

  testWidgets('when no other work is pending, it should leave the scheduler idle', (tester) async {
    await tester.pumpWidget(VisibilityListener(onAppear: () {}, child: const SizedBox.expand()));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('when a pinned header clips a row, it should report the last visible pixel of the row', (tester) async {
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);
    final events = <double>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: Center(
          child: SizedBox.square(
            dimension: 120,
            child: CustomScrollView(
              controller: scrollController,
              slivers: [
                const PinnedHeaderSliver(child: SizedBox(height: 40)),
                SliverList.list(
                  children: [
                    VisibilityListener(
                      onAppear: () => events.add(scrollController.offset),
                      onDisappear: () => events.add(-scrollController.offset),
                      child: const SizedBox(height: 40),
                    ),
                    const SizedBox(height: 400),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    for (final offset in [39.0, 40.0, 45.0, 39.0]) {
      scrollController.jumpTo(offset);
      await tester.pump();
    }
    expect(events, [0, -40, 39]);
  });

  testWidgets('when an ancestor hides a retained layer, it should report disappearance and reappearance', (
    tester,
  ) async {
    final events = <bool>[];
    for (final opacity in [1.0, 0.5, 0.0, 0.5, 1.0]) {
      await tester.pumpWidget(
        Opacity(
          opacity: opacity,
          child: RepaintBoundary(
            child: VisibilityListener(
              onAppear: () => events.add(true),
              onDisappear: () => events.add(false),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
    }
    expect(events, [true, false, true]);
  });

  testWidgets('when rotation brings a child back inside a clip, it should report its projected bounds', (tester) async {
    final events = <bool>[];
    for (final turn in [0.0, 1.0, 0.0]) {
      await tester.pumpWidget(
        Center(
          child: SizedBox.square(
            dimension: 40,
            child: ClipRect(
              child: Transform.rotate(
                angle: turn,
                child: Transform.translate(
                  offset: const Offset(40, 0),
                  child: RepaintBoundary(
                    child: VisibilityListener(
                      onAppear: () => events.add(true),
                      onDisappear: () => events.add(false),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    expect(events, [true, false]);
  });

  testWidgets('when the cross axis becomes clipped, it should restore the correct tiles on return', (tester) async {
    final events = <(int, double, bool)>[];
    for (final x in [0.0, 10.0, 20.0, -10.0, 0.0]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Center(
            child: SizedBox.square(
              dimension: 20,
              child: ClipRect(
                child: Transform.translate(
                  offset: Offset(x, 0),
                  child: SingleChildScrollView(
                    child: RepaintBoundary(
                      child: Column(
                        children: [
                          for (var row = 0; row < 40; row++)
                            Row(
                              children: [
                                for (var i = 2 * row; i < 2 * row + 2; i++)
                                  VisibilityListener(
                                    onAppear: () => events.add((i, x, true)),
                                    onDisappear: () => events.add((i, x, false)),
                                    child: const SizedBox(width: 10, height: 20),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    expect(events, [
      (0, 0.0, true),
      (1, 0.0, true),
      (1, 10.0, false),
      (0, 20.0, false),
      (1, -10.0, true),
      (0, 0.0, true),
    ]);
  });
}
