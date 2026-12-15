import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/src/device/device_settings_resume.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final transition = binding.handleAppLifecycleStateChanged;

  void regainFocus() {
    transition(.inactive);
    transition(.resumed);
  }

  void background() {
    transition(.inactive);
    transition(.hidden);
    transition(.paused);
  }

  testWidgets('when returning from the background, it should run only once across later resumes', (tester) async {
    var calls = 0;
    await DeviceSettingsResume.open(launch: () async => true, onResume: () => calls++);
    background();
    transition(.hidden);
    transition(.inactive);
    transition(.resumed);
    await tester.pump(Duration.zero);
    regainFocus();
    await tester.pump(Duration.zero);
    expect(calls, 1);
  });

  testWidgets('when focus returns before launch completes, it should deliver after success', (tester) async {
    final launch = Completer<bool>();
    final events = <String>[];
    final result = DeviceSettingsResume.open(launch: () => launch.future, onResume: () => events.add('resume'));
    regainFocus();
    await tester.pump(Duration.zero);
    launch.complete(true);
    events.add('opened: ${await result}');
    await tester.pump(Duration.zero);
    expect(events, ['opened: true', 'resume']);
  });

  testWidgets('when focus is lost again before delivery, it should wait for the next resume', (tester) async {
    final events = <String>[];
    await DeviceSettingsResume.open(launch: () async => true, onResume: () => events.add('resume'));
    regainFocus();
    transition(.inactive);
    await tester.pump(Duration.zero);
    events.add('inactive');
    transition(.resumed);
    await tester.pump(Duration.zero);
    expect(events, ['inactive', 'resume']);
  });

  testWidgets('when a quick return precedes rejection, it should discard the callback', (tester) async {
    var calls = 0;
    final result = DeviceSettingsResume.open(launch: () async => false, onResume: () => calls++);
    regainFocus();
    final opened = await result;
    regainFocus();
    await tester.pump(Duration.zero);
    expect((opened, calls), (false, 0));
  });

  testWidgets('when launch throws, it should preserve the error and cancel the callback', (tester) async {
    final failure = Exception();
    Object? error;
    var calls = 0;
    try {
      await DeviceSettingsResume.open(launch: () => throw failure, onResume: () => calls++);
    } on Exception catch (caught) {
      error = caught;
    }
    regainFocus();
    await tester.pump(Duration.zero);
    expect((error, calls), (failure, 0));
  });

  testWidgets('when a previous launch finishes late, it should keep only the latest callback', (tester) async {
    final first = Completer<bool>();
    final events = <String>[];
    final result = DeviceSettingsResume.open(launch: () => first.future, onResume: () => events.add('first'));
    await DeviceSettingsResume.open(launch: () async => true, onResume: () => events.add('second'));
    first.complete(false);
    await result;
    regainFocus();
    await tester.pump(Duration.zero);
    expect(events, ['second']);
  });

  testWidgets('when a new launch omits onResume, it should clear a queued callback', (tester) async {
    var calls = 0;
    await DeviceSettingsResume.open(launch: () async => true, onResume: () => calls++);
    regainFocus();
    await DeviceSettingsResume.open(launch: () async => true, onResume: null);
    await tester.pump(Duration.zero);
    expect(calls, 0);
  });

  testWidgets('when detached, it should discard the pending return', (tester) async {
    var calls = 0;
    await DeviceSettingsResume.open(launch: () async => true, onResume: () => calls++);
    background();
    transition(.detached);
    transition(.resumed);
    await tester.pump(Duration.zero);
    expect(calls, 0);
  });
}
