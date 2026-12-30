import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const duration = Duration(seconds: 1);
  late List<AnimationStatus> statuses;

  _TrackingController createController(WidgetTester tester) {
    final controller = _TrackingController(vsync: tester, duration: duration);
    addTearDown(controller.dispose);
    return controller;
  }

  Future<void> mount(WidgetTester tester, {required Animation<Object?> animation}) => tester.pumpWidget(
    AnimationStatusBuilder(
      animation: animation,
      builder: (_, status, _) {
        statuses.add(status);
        return const SizedBox.shrink();
      },
    ),
  );

  setUp(() => statuses = []);

  for (final initial in [AnimationStatus.dismissed, AnimationStatus.completed]) {
    testWidgets('when mounted at ${initial.name}, it should deliver the initial status', (tester) async {
      final animationController = createController(tester)..value = initial.isCompleted ? 1 : 0;
      await mount(tester, animation: animationController);
      expect(statuses, [initial]);
    });
  }

  testWidgets('when playing in both directions, it should build for each status change', (tester) async {
    final animationController = createController(tester);
    await mount(tester, animation: animationController);
    animationController.forward();
    await tester.pump();
    await tester.pumpAndSettle();
    animationController.reverse();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(statuses, <AnimationStatus>[.dismissed, .forward, .completed, .reverse, .dismissed]);
  });

  testWidgets('when only values change, it should skip intermediate frames', (tester) async {
    final animationController = createController(tester);
    await mount(tester, animation: animationController);
    animationController.forward();
    await tester.pump();
    statuses.clear();
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    animationController.stop();
    expect(statuses, isEmpty);
  });

  testWidgets('when stopped without a status change, it should skip rebuilding', (tester) async {
    final animationController = createController(tester)..forward();
    await mount(tester, animation: animationController);
    animationController.stop();
    await tester.pump();
    expect(statuses, <AnimationStatus>[.forward]);
  });

  for (final nullable in [false, true]) {
    testWidgets('when animating ${nullable ? "nullable colors" : "offsets"}, it should observe status', (tester) async {
      final animationController = createController(tester);
      final animation = nullable
          ? ColorTween().animate(animationController)
          : Tween<Offset>(begin: Offset.zero, end: const Offset(1, 0)).animate(animationController);
      await mount(tester, animation: animation);
      animationController.value = 1;
      await tester.pump();
      expect(statuses, <AnimationStatus>[.dismissed, .completed]);
    });
  }

  testWidgets('when replacing the animation, it should read the new status immediately', (tester) async {
    final animationController = createController(tester);
    await mount(tester, animation: animationController);
    await mount(tester, animation: createController(tester)..value = 1);
    expect(statuses, <AnimationStatus>[.dismissed, .completed]);
  });

  testWidgets('when the old source changes, it should ignore the notification', (tester) async {
    final animationController = createController(tester);
    await mount(tester, animation: animationController);
    await mount(tester, animation: createController(tester));
    statuses.clear();
    animationController.value = 1;
    await tester.pump();
    expect(statuses, isEmpty);
  });

  testWidgets('when the replacement changes, it should rebuild once', (tester) async {
    final animationController = createController(tester);
    final replacement = createController(tester);
    await mount(tester, animation: animationController);
    await mount(tester, animation: replacement);
    statuses.clear();
    replacement.value = 1;
    await tester.pump();
    expect(statuses, <AnimationStatus>[.completed]);
  });

  testWidgets('when the parent rebuilds with the same source, it should keep one subscription', (tester) async {
    final animationController = createController(tester);
    await mount(tester, animation: animationController);
    await mount(tester, animation: animationController);
    expect(animationController.subscriptions, 1);
  });

  testWidgets('when the parent replaces the builder, it should use the new callback', (tester) async {
    final animationController = createController(tester);
    await mount(tester, animation: animationController);
    await tester.pumpWidget(
      AnimationStatusBuilder(
        animation: animationController,
        builder: (_, status, _) => SizedBox(key: ValueKey(status)),
      ),
    );
    animationController.value = 1;
    await tester.pump();
    expect(find.byKey(const ValueKey(AnimationStatus.completed)), findsOneWidget);
  });

  testWidgets('when the child changes, it should pass the replacement to the builder', (tester) async {
    final animationController = createController(tester);
    for (final size in [10.0, 20.0]) {
      await tester.pumpWidget(
        AnimationStatusBuilder(
          animation: animationController,
          builder: (_, _, child) => child!,
          child: SizedBox.square(dimension: size),
        ),
      );
    }
    expect(tester.widget<SizedBox>(find.byType(SizedBox)).width, 20);
  });

  testWidgets('when the child is omitted, it should pass null', (tester) async {
    Widget? received = const SizedBox.shrink();
    await tester.pumpWidget(
      AnimationStatusBuilder(
        animation: createController(tester),
        builder: (_, _, child) {
          received = child;
          return const SizedBox.shrink();
        },
      ),
    );
    expect(received, isNull);
  });

  testWidgets('when a child is supplied, it should pass the original instance', (tester) async {
    final child = SizedBox(key: UniqueKey());
    await tester.pumpWidget(
      AnimationStatusBuilder(
        animation: createController(tester),
        builder: (_, _, child) => child!,
        child: child,
      ),
    );
    expect(tester.widget(find.byType(SizedBox)), same(child));
  });

  testWidgets('when status changes, it should preserve a stateful child in the same position', (tester) async {
    final animationController = createController(tester);
    await tester.pumpWidget(
      AnimationStatusBuilder(
        animation: animationController,
        builder: (_, status, child) => IgnorePointer(ignoring: !status.isCompleted, child: child),
        child: StatefulBuilder(builder: (_, _) => const SizedBox.shrink()),
      ),
    );
    final child = find.byType(StatefulBuilder);
    final original = tester.state(child);
    animationController.value = 1;
    await tester.pump();
    expect(tester.state(child), same(original));
  });

  testWidgets('when unmounted, it should detach its status listener', (tester) async {
    final animationController = createController(tester);
    await mount(tester, animation: animationController);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(animationController.subscriptions, 0);
  });

  testWidgets('when unmounted, it should leave the external controller usable', (tester) async {
    final animationController = createController(tester);
    await mount(tester, animation: animationController);
    await tester.pumpWidget(const SizedBox.shrink());
    animationController.value = 1;
    expect(animationController.isCompleted, isTrue);
  });
}

class _TrackingController extends AnimationController {
  new({required super.vsync, required super.duration});

  int subscriptions = 0;

  @override
  void addStatusListener(AnimationStatusListener listener) {
    super.addStatusListener(listener);
    subscriptions++;
  }

  @override
  void removeStatusListener(AnimationStatusListener listener) {
    super.removeStatusListener(listener);
    subscriptions--;
  }
}
