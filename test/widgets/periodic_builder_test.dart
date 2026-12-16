import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const second = Duration(seconds: 1);
  const minute = Duration(minutes: 1);

  testWidgets('when first displayed, it should build immediately', (tester) async {
    final scene = PeriodicBuilderScene(tester);
    await scene.mount();
    expect(scene.builds, 1);
  });

  testWidgets('when less than one interval has passed, it should keep the original content', (tester) async {
    final scene = PeriodicBuilderScene(tester);
    await scene.mount();
    await tester.pump(const Duration(milliseconds: 999));
    expect(scene.builds, 1);
  });

  testWidgets('when several intervals pass, it should rebuild at each interval', (tester) async {
    final scene = PeriodicBuilderScene(tester);
    await scene.mount();
    for (var i = 0; i < 3; i++) {
      await tester.pump(second);
    }
    expect(scene.builds, 4);
  });

  for (final (interval, age, delay) in [
    (minute, const Duration(seconds: 155), const Duration(seconds: 25)),
    (minute, const Duration(minutes: 2), minute),
    (const Duration(seconds: 7), const Duration(seconds: 18), const Duration(seconds: 3)),
    (second, const Duration(microseconds: 300500), const Duration(milliseconds: 700)),
  ]) {
    testWidgets('when the anchor is $age ago with interval $interval, it should first refresh after $delay', (
      tester,
    ) async {
      final scene = PeriodicBuilderScene(tester);
      await scene.mount(interval: interval, anchor: scene.now.subtract(age));
      await tester.pump(delay - const Duration(microseconds: 1));
      final before = scene.builds;
      await tester.pump(const Duration(microseconds: 1));
      expect((before, scene.builds), (1, 2));
    });
  }

  testWidgets('when a callback runs late, it should return to the original schedule', (tester) async {
    final scene = PeriodicBuilderScene(tester);
    await scene.mount(interval: minute, anchor: scene.now);
    scene.clockOffset = const Duration(seconds: 13);
    await tester.pump(minute);
    await tester.pump(const Duration(seconds: 47));
    expect(scene.builds, 3);
  });

  testWidgets('when a parent rebuilds, it should preserve the pending update', (tester) async {
    final scene = PeriodicBuilderScene(tester);
    await scene.mount(interval: minute);
    await tester.pump(second);
    await scene.mount(interval: minute);
    await tester.pump(const Duration(seconds: 59));
    expect(scene.builds, 3);
  });

  testWidgets('when the interval changes, it should replace the previous schedule', (tester) async {
    final scene = PeriodicBuilderScene(tester);
    await scene.mount();
    await scene.mount(interval: minute);
    await tester.pump(second);
    final before = scene.builds;
    await tester.pump(const Duration(seconds: 59));
    expect((before, scene.builds), (2, 3));
  });

  for (final remove in [false, true]) {
    testWidgets('when the anchor is ${remove ? 'removed' : 'changed'}, it should use the new schedule', (tester) async {
      final scene = PeriodicBuilderScene(tester);
      await scene.mount(interval: minute, anchor: scene.now.subtract(const Duration(seconds: 59)));
      await scene.mount(interval: minute, anchor: remove ? null : scene.now.subtract(const Duration(seconds: 30)));
      await tester.pump(second);
      final before = scene.builds;
      await tester.pump(Duration(seconds: remove ? 59 : 29));
      expect((before, scene.builds), (2, 3));
    });
  }

  testWidgets('when backgrounded, it should pause until the app resumes and refresh immediately', (tester) async {
    final scene = PeriodicBuilderScene(tester);
    await scene.mount();
    tester.binding.handleAppLifecycleStateChanged(.paused);
    await tester.pump(const Duration(seconds: 3));
    final paused = scene.builds;
    tester.binding.handleAppLifecycleStateChanged(.resumed);
    await tester.pump();
    final resumed = scene.builds;
    await tester.pump(second);
    expect((paused, resumed, scene.builds), (1, 2, 3));
  });

  testWidgets('when tickers are muted, it should pause and refresh as soon as they resume', (tester) async {
    final scene = PeriodicBuilderScene(tester);
    await scene.mount();
    await scene.mount(enabled: false);
    final hidden = scene.builds;
    await tester.pump(const Duration(seconds: 3));
    final paused = scene.builds;
    await scene.mount();
    final visible = scene.builds;
    await tester.pump(second);
    expect((paused, visible, scene.builds), (hidden, hidden + 1, hidden + 2));
  });

  testWidgets('when removed, it should cancel pending updates', (tester) async {
    final scene = PeriodicBuilderScene(tester);
    await scene.mount();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(second);
    expect(scene.builds, 1);
  });

  for (final interval in [Duration.zero, const Duration(seconds: -1)]) {
    testWidgets('when the interval is $interval, it should report an invalid duration', (tester) async {
      await PeriodicBuilderScene(tester).mount(interval: interval);
      expect(tester.takeException(), isAssertionError);
    });
  }
}

class PeriodicBuilderScene {
  new(this.tester);

  final WidgetTester tester;
  int builds = 0;
  Duration clockOffset = Duration.zero;

  DateTime get now => tester.binding.clock.now().add(clockOffset);

  Future<void> mount({
    Duration interval = const Duration(seconds: 1),
    DateTime? anchor,
    bool enabled = true,
  }) => withClock(
    Clock(() => now),
    () => tester.pumpWidget(
      TickerMode(
        enabled: enabled,
        child: PeriodicBuilder(
          interval: interval,
          anchor: anchor,
          builder: (context) {
            builds++;
            return const SizedBox.shrink();
          },
        ),
      ),
    ),
  );
}
