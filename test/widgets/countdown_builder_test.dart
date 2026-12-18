import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  for (final (initial, next) in [
    (const Duration(days: 1, seconds: 10), const Duration(hours: 23, minutes: 59, seconds: 59)),
    (const Duration(hours: 1, seconds: 10), const Duration(minutes: 59, seconds: 59)),
    (const Duration(minutes: 1, seconds: 10), const Duration(seconds: 59)),
    (const Duration(days: 3, seconds: 10), const Duration(days: 2, hours: 23, minutes: 59, seconds: 59)),
  ]) {
    testWidgets('when adapting from $initial, it should first rebuild at $next', (tester) async {
      await CountdownBuilderTestScene.run(tester, (scene) async {
        await scene.mount(endsAt: clock.now().add(initial), adaptive: true);
        await tester.pump(const Duration(seconds: 10));
        await tester.pump(const Duration(seconds: 1));
        expect(scene.builds, [initial, next]);
      });
    });
  }

  testWidgets('when adapting through fractional seconds, it should render zero and complete once', (tester) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      const initial = Duration(milliseconds: 1500);
      await scene.mount(endsAt: clock.now().add(initial), adaptive: true);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(seconds: 1));
      expect(
        [scene.builds, scene.completions],
        [
          [initial, const Duration(seconds: 1), Duration.zero],
          [Duration.zero],
        ],
      );
    });
  });

  testWidgets('when switching to adaptive mode, it should cancel the fixed one-second updates', (tester) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      final deadline = clock.now().add(const Duration(minutes: 5, seconds: 20));
      await scene.mount(endsAt: deadline, interval: const Duration(seconds: 1));
      await scene.mount(endsAt: deadline, adaptive: true);
      await tester.pump(const Duration(seconds: 10));
      expect(scene.builds, hasLength(2));
    });
  });

  testWidgets('when resuming an adaptive countdown after expiry, it should complete once', (tester) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      await scene.mount(endsAt: clock.now().add(const Duration(hours: 2)), adaptive: true);
      tester.binding.handleAppLifecycleStateChanged(.paused);
      await tester.pump(const Duration(hours: 3));
      tester.binding.handleAppLifecycleStateChanged(.resumed);
      await tester.pump();
      expect(scene.completions, [Duration.zero]);
    });
  });

  testWidgets('when mounted before the deadline, it should build immediately with the remaining duration', (
    tester,
  ) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      await scene.mount(endsAt: clock.now().add(const Duration(seconds: 12)));
      expect(scene.remaining, const Duration(seconds: 12));
    });
  });

  testWidgets('when mounted at different times, it should update on the same deadline boundaries', (tester) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      final endsAt = clock.now().add(const Duration(seconds: 13));
      await scene.mount(endsAt: endsAt);
      await tester.pump(const Duration(seconds: 1));
      await scene.mount(endsAt: endsAt, showSecond: true);
      await tester.pump(const Duration(seconds: 2, microseconds: 1));
      expect(
        (scene.remaining, scene.secondRemaining),
        (const Duration(seconds: 9, microseconds: 999999), const Duration(seconds: 9, microseconds: 999999)),
      );
    });
  });

  testWidgets('when expiry comes before an interval elapses, it should deliver zero before completing once', (
    tester,
  ) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      await scene.mount(endsAt: clock.now().add(const Duration(seconds: 2)));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 10));
      expect(scene.completions, [Duration.zero]);
    });
  });

  testWidgets('when supplied an expired deadline, it should render zero without calling completion', (tester) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      await scene.mount(endsAt: clock.now().subtract(const Duration(seconds: 1)));
      await tester.pump(const Duration(seconds: 1));
      expect((scene.remaining, scene.completions.length), (Duration.zero, 0));
    });
  });

  testWidgets('when resuming after background expiry, it should catch up and complete once', (tester) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      await scene.mount(endsAt: clock.now().add(const Duration(seconds: 2)));
      tester.binding.handleAppLifecycleStateChanged(.paused);
      await tester.pump(const Duration(seconds: 3));
      final whilePaused = (scene.remaining, scene.completions.length);
      tester.binding.handleAppLifecycleStateChanged(.resumed);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect((whilePaused, scene.completions.single), ((const Duration(seconds: 2), 0), Duration.zero));
    });
  });

  testWidgets('when the deadline is replaced, it should complete only the new active deadline', (tester) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      await scene.mount(endsAt: clock.now().add(const Duration(seconds: 2)));
      await tester.pump(const Duration(seconds: 1));
      await scene.mount(endsAt: clock.now().add(const Duration(seconds: 3)));
      await tester.pump(const Duration(seconds: 1));
      final originalCompletionCount = scene.completions.length;
      await tester.pump(const Duration(seconds: 2));
      expect((originalCompletionCount, scene.completions.single), (0, Duration.zero));
    });
  });

  testWidgets('when the interval changes, it should use the new deadline-aligned cadence', (tester) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      final endsAt = clock.now().add(const Duration(seconds: 13));
      await scene.mount(endsAt: endsAt);
      await tester.pump(const Duration(seconds: 1));
      await scene.mount(endsAt: endsAt, interval: const Duration(seconds: 2));
      await tester.pump(const Duration(microseconds: 1));
      expect(scene.remaining, const Duration(seconds: 11, microseconds: 999999));
    });
  });

  testWidgets('when disposed before expiry, it should cancel updates and completion', (tester) async {
    await CountdownBuilderTestScene.run(tester, (scene) async {
      await scene.mount(endsAt: clock.now().add(const Duration(seconds: 2)));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
      expect(scene.completions, isEmpty);
    });
  });
}

class CountdownBuilderTestScene {
  new(this.tester);

  final WidgetTester tester;
  final completions = <Duration>[];
  final builds = <Duration>[];
  Duration get remaining => builds.last;

  void _complete() => completions.add(remaining);

  Widget _build(BuildContext context, Duration value) {
    builds.add(value);
    return const SizedBox.shrink();
  }

  Duration secondRemaining = Duration.zero;

  static Future<void> run(
    WidgetTester tester,
    Future<void> Function(CountdownBuilderTestScene scene) test,
  ) => withClock(Clock(() => tester.binding.clock.now()), () => test(CountdownBuilderTestScene(tester)));

  Future<void> mount({
    required DateTime endsAt,
    Duration interval = const Duration(seconds: 5),
    bool showSecond = false,
    bool adaptive = false,
  }) => tester.pumpWidget(
    Directionality(
      textDirection: .ltr,
      child: Column(
        children: [
          if (adaptive)
            CountdownBuilder.adaptive(endsAt: endsAt, onComplete: _complete, builder: _build)
          else
            CountdownBuilder(endsAt: endsAt, updateInterval: interval, onComplete: _complete, builder: _build),
          if (showSecond)
            CountdownBuilder(
              endsAt: endsAt,
              updateInterval: interval,
              builder: (context, value) {
                secondRemaining = value;
                return const SizedBox.shrink();
              },
            ),
        ],
      ),
    ),
  );
}
