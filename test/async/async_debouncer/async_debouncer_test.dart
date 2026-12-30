import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const delay = Duration(milliseconds: 300);
  late AsyncDebouncer<int> debounce;

  setUp(() => debounce = AsyncDebouncer(delay: delay));

  group('Scheduling', () {
    testWidgets('when a callback returns a value, it should deliver it after the delay', (tester) async {
      final result = debounce(() => 42);
      await tester.pump(delay);
      expect(await result, 42);
    });

    testWidgets('when a callback returns a future, it should wait for its result', (tester) async {
      final response = Completer<int>();
      final result = debounce(() => response.future);
      await tester.pump(delay);
      response.complete(42);
      expect(await result, 42);
    });

    testWidgets('when input changes, it should restart the full delay', (tester) async {
      var calls = 0;
      final first = debounce(() => ++calls);
      await tester.pump(const Duration(milliseconds: 200));
      final last = debounce(() => ++calls);
      await tester.pump(const Duration(milliseconds: 299));
      final beforeDeadline = calls;
      await tester.pump(const Duration(milliseconds: 1));
      await Future.wait([first, last]);
      expect((beforeDeadline, calls), (0, 1));
    });

    testWidgets('when replacing pending work, it should run only the last callback', (tester) async {
      final calls = <String>[];
      final first = debounce(() {
        calls.add('first');
        return 1;
      });
      final last = debounce(() {
        calls.add('last');
        return 2;
      });
      await tester.pump(delay);
      await Future.wait([first, last]);
      expect(calls, ['last']);
    });

    testWidgets('when calls overlap during the delay, it should return the same future', (tester) async {
      final first = debounce(() => 1);
      final last = debounce(() => 2);
      await tester.pump(delay);
      expect(last, same(first));
    });

    testWidgets('when several callers wait, it should deliver the latest value to each', (tester) async {
      final results = Future.wait([debounce(() => 1), debounce(() => 2)]);
      await tester.pump(delay);
      expect(await results, [2, 2]);
    });

    testWidgets('when the latest callback fails, it should deliver its error to earlier callers', (tester) async {
      final failure = StateError('failed');
      final first = debounce(() => 1);
      final reported = expectLater(first, throwsA(same(failure)));
      unawaited(debounce(() => throw failure));
      await tester.pump(delay);
      await reported;
    });

    testWidgets('when the delay is zero, it should still defer execution', (tester) async {
      var calls = 0;
      final result = AsyncDebouncer<int>(delay: Duration.zero)(() => ++calls);
      final immediate = calls;
      await tester.pump(Duration.zero);
      expect((immediate, await result), (0, 1));
    });

    test('when the delay is negative, it should reject the configuration in debug mode', () {
      expect(() => AsyncDebouncer<int>(delay: -delay), throwsAssertionError);
    });
  });

  group('Running callbacks', () {
    testWidgets('when new input arrives, it should cancel the running result immediately', (tester) async {
      final response = Completer<int>();
      final first = debounce(() => response.future);
      final canceled = expectLater(first, throwsA(isA<DebouncerCanceledException>()));
      await tester.pump(delay);
      final last = debounce(() => 2);
      await canceled;
      response.complete(1);
      await tester.pump(delay);
      await last;
    });

    for (final fails in [false, true]) {
      testWidgets('when superseded work ${fails ? "fails" : "succeeds"}, it should keep the new result', (
        tester,
      ) async {
        final response = Completer<int>();
        final first = debounce(() => response.future).onError<DebouncerCanceledException>((_, _) => -1);
        await tester.pump(delay);
        final last = debounce(() => 2);
        if (fails) {
          response.completeError(StateError('discarded'));
        } else {
          response.complete(1);
        }
        await tester.pump(delay);
        expect((await first, await last), (-1, 2));
      });
    }

    testWidgets('when switchLatest is disabled, it should preserve running callbacks', (tester) async {
      final independent = AsyncDebouncer<int>(delay: delay, switchLatest: false);
      final response = Completer<int>();
      final first = independent(() => response.future);
      await tester.pump(delay);
      final second = independent(() => 2);
      await tester.pump(delay);
      response.complete(1);
      expect((await first, await second), (1, 2));
    });
  });

  group('Cancellation', () {
    testWidgets('when several callbacks are active, it should cancel running and pending results together', (
      tester,
    ) async {
      final independent = AsyncDebouncer<int>(delay: delay, switchLatest: false);
      final response = Completer<int>();
      Future<int> request() => independent(() => response.future).onError<DebouncerCanceledException>((_, _) => -1);

      final first = request();
      await tester.pump(delay);
      final second = request();
      await tester.pump(delay);
      final pending = request();
      independent.cancel();
      response.complete(1);
      await tester.pump(delay);

      expect(await Future.wait([first, second, pending]), [-1, -1, -1]);
    });

    for (final running in [false, true]) {
      testWidgets('when canceling ${running ? "running" : "pending"} work, it should signal cancellation', (
        tester,
      ) async {
        final response = Completer<int>();
        final result = debounce(() => response.future);
        final canceled = expectLater(result, throwsA(isA<DebouncerCanceledException>()));
        if (running) await tester.pump(delay);
        debounce.cancel();
        await canceled;
        response.complete(42);
      });
    }

    testWidgets('when canceled during the delay, it should never invoke the callback', (tester) async {
      var calls = 0;
      final result = debounce(() => ++calls).onError<DebouncerCanceledException>((_, _) => -1);
      debounce.cancel();
      await tester.pump(delay);
      expect((calls, await result), (0, -1));
    });

    testWidgets('when canceled, it should accept a new call immediately', (tester) async {
      final canceled = debounce(() => 1).onError<DebouncerCanceledException>((_, _) => -1);
      debounce.cancel();
      final next = debounce(() => 2);
      await tester.pump(delay);
      expect((await canceled, await next), (-1, 2));
    });

    test('when idle, it should allow repeated cancellation', () {
      debounce.cancel();
      expect(debounce.cancel, returnsNormally);
    });
  });
}
