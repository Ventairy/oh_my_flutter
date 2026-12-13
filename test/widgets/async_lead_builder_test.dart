import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when enabled, it should start ready to run', (tester) async {
    final scene = _Scene();
    await tester.pumpWidget(scene.widget(() {}));
    expect(scene.state, (true, false));
  });

  testWidgets('when the action is null, it should start disabled', (tester) async {
    final scene = _Scene();
    await tester.pumpWidget(scene.widget(null));
    expect(scene.state, (false, false));
  });

  testWidgets('when the action is synchronous, it should execute without rebuilding', (tester) async {
    final scene = _Scene();
    var calls = 0;
    await tester.pumpWidget(
      scene.widget(() {
        calls++;
      }),
    );
    final result = scene.run!();
    final immediateCalls = calls;
    await result;
    await tester.pump();
    expect((immediateCalls, scene.builds), (1, 1));
  });

  testWidgets('when pending, it should disable run and report progress', (tester) async {
    final scene = _Scene();
    final pending = Completer<void>();
    await tester.pumpWidget(scene.widget(() => pending.future));
    final result = scene.run!();
    await tester.pump();
    expect(scene.state, (false, true));
    pending.complete();
    await result;
  });

  testWidgets('when called twice before rebuilding, it should only run once', (tester) async {
    final scene = _Scene();
    final pending = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      scene.widget(() {
        calls++;
        return pending.future;
      }),
    );
    final first = scene.run!();
    final second = scene.run!();
    pending.complete();
    await Future.wait([first, second]);
    expect(calls, 1);
  });

  testWidgets('when called from inside the action, it should ignore the nested call', (tester) async {
    final scene = _Scene();
    var calls = 0;
    await tester.pumpWidget(
      scene.widget(() {
        calls++;
        if (calls == 1) unawaited(scene.run!());
      }),
    );
    await scene.run!();
    expect(calls, 1);
  });

  testWidgets('when busy, it should complete a saved callback immediately without running again', (tester) async {
    final scene = _Scene();
    final pending = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      scene.widget(() {
        calls++;
        return pending.future;
      }),
    );
    final run = scene.run!;
    final first = run();
    await tester.pump();
    var ignored = false;
    final second = run().then((_) {
      ignored = true;
    });
    await tester.pump();
    final completedWhileBusy = ignored;
    pending.complete();
    await Future.wait([first, second]);
    expect((completedWhileBusy, calls), (true, 1));
  });

  testWidgets('when the action completes, it should return to idle and accept another run', (tester) async {
    final scene = _Scene();
    final pending = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      scene.widget(() {
        calls++;
        return pending.future;
      }),
    );
    final result = scene.run!();
    await tester.pump();
    pending.complete();
    await result;
    await tester.pump();
    await scene.run!();
    expect((scene.state, calls), ((true, false), 2));
  });

  testWidgets('when the action throws synchronously, it should propagate the error and allow retry', (tester) async {
    final scene = _Scene();
    final failure = StateError('failed');
    var calls = 0;
    await tester.pumpWidget(
      scene.widget(() {
        calls++;
        if (calls == 1) throw failure;
      }),
    );
    Object? error;
    final result = scene.run!();
    try {
      await result;
    } on Object catch (caught) {
      error = caught;
    }
    await scene.run!();
    expect((error, calls, scene.builds), (failure, 2, 1));
  });

  testWidgets('when the future fails, it should propagate the error and restore idle state', (tester) async {
    final scene = _Scene();
    final pending = Completer<void>();
    final failure = StateError('failed');
    await tester.pumpWidget(scene.widget(() => pending.future));
    final result = scene.run!();
    await tester.pump();
    pending.completeError(failure);
    Object? error;
    try {
      await result;
    } on Object catch (caught) {
      error = caught;
    }
    await tester.pump();
    expect((error, scene.state), (failure, (true, false)));
  });

  testWidgets('when the action changes, it should use the replacement after completion', (tester) async {
    final scene = _Scene();
    final pending = Completer<void>();
    await tester.pumpWidget(scene.widget(() => pending.future));
    final result = scene.run!();
    var calls = 0;
    await tester.pumpWidget(
      scene.widget(() {
        calls++;
      }),
    );
    final during = scene.state;
    pending.complete();
    await result;
    await tester.pump();
    await scene.run!();
    expect((during, calls), ((false, true), 1));
  });

  testWidgets('when the action is removed, it should remain disabled after completion', (tester) async {
    final scene = _Scene();
    final pending = Completer<void>();
    await tester.pumpWidget(scene.widget(() => pending.future));
    final result = scene.run!();
    await tester.pumpWidget(scene.widget(null));
    final during = scene.state;
    pending.complete();
    await result;
    await tester.pump();
    expect((during, scene.state), ((false, true), (false, false)));
  });

  testWidgets('when disposed while running, it should allow completion without lifecycle errors', (tester) async {
    final scene = _Scene();
    final pending = Completer<void>();
    await tester.pumpWidget(scene.widget(() => pending.future));
    final result = scene.run!();
    await tester.pumpWidget(const SizedBox.shrink());
    pending.complete();
    await result;
    expect(tester.takeException(), isNull);
  });

  testWidgets('when disposed, it should ignore saved callbacks', (tester) async {
    final scene = _Scene();
    var calls = 0;
    await tester.pumpWidget(
      scene.widget(() {
        calls++;
      }),
    );
    final run = scene.run!;
    await tester.pumpWidget(const SizedBox.shrink());
    await run();
    expect(calls, 0);
  });

  testWidgets('when two builders share an action, it should run independently for each', (tester) async {
    final first = _Scene();
    final second = _Scene();
    final pending = Completer<void>();
    var calls = 0;
    Future<void> action() {
      calls++;
      return pending.future;
    }

    await tester.pumpWidget(Column(children: [first.widget(action), second.widget(action)]));
    final results = [first.run!(), second.run!()];
    await tester.pump();
    expect((first.state, second.state, calls), ((false, true), (false, true), 2));
    pending.complete();
    await Future.wait(results);
  });
}

class _Scene {
  Future<void> Function()? run;
  late bool isRunning;
  int builds = 0;

  (bool, bool) get state => (run != null, isRunning);

  Widget widget(FutureOr<void> Function()? action) {
    return AsyncLeadBuilder(
      action: action,
      builder: (context, run, isRunning) {
        builds++;
        this.run = run;
        this.isRunning = isRunning;
        return const SizedBox.shrink();
      },
    );
  }
}
