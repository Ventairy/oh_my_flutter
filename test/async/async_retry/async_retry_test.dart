import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const second = Duration(seconds: 1);
  final offline = Exception('offline');

  test('when called, it should start immediately and accept different result types', () async {
    final retry = AsyncRetry(delay: (_) => second);
    var started = false;
    final first = retry(() => started = true);
    final secondCall = retry(() async => 3);
    expect((started, await first, await secondCall), (true, true, 3));
  });

  for (final asynchronous in [false, true]) {
    testWidgets('when work fails (async: $asynchronous), it should delay from the failure', (tester) async {
      final retry = AsyncRetry(delay: (_) => second);
      final gate = Completer<int>();
      var attempts = 0;
      final result = retry(() {
        if (++attempts > 1) return 3;
        if (asynchronous) return gate.future;
        throw offline;
      });
      if (asynchronous) {
        await tester.pump(const Duration(seconds: 5));
        gate.completeError(offline);
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 999));
      final beforeDeadline = attempts;
      await tester.pump(const Duration(milliseconds: 1));
      expect((beforeDeadline, await result), (1, 3));
    });
  }

  testWidgets('when delays vary, it should number retries from one', (tester) async {
    final start = tester.binding.clock.now();
    final times = <Duration>[];
    final retry = AsyncRetry(delay: (number) => Duration(seconds: number));
    final result = retry(() {
      times.add(tester.binding.clock.now().difference(start));
      if (times.length < 3) throw offline;
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await result;
    expect(times, [Duration.zero, second, const Duration(seconds: 3)]);
  });

  testWidgets('when delay is zero, it should yield before retrying', (tester) async {
    var attempts = 0;
    final result = AsyncRetry(delay: (_) => Duration.zero)(() {
      if (++attempts == 1) throw offline;
    });
    await tester.pump();
    final beforeTimer = attempts;
    await tester.pump(Duration.zero);
    await result;
    expect((beforeTimer, attempts), (1, 2));
  });

  testWidgets('when no limit is set, it should keep trying eligible failures', (tester) async {
    var attempts = 0;
    final retry = AsyncRetry(delay: (_) => second, when: (e) => identical(e, offline));
    final result = retry(() {
      if (++attempts < 21) throw offline;
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 24));
    await result;
    expect(attempts, 21);
  });

  for (final limit in [1, 3]) {
    testWidgets('when maxAttempts is $limit, it should preserve the final error and stack without another delay', (
      tester,
    ) async {
      var attempts = 0;
      var delays = 0;
      final trace = StackTrace.current;
      final retry = AsyncRetry(
        maxAttempts: limit,
        delay: (_) {
          delays++;
          return second;
        },
      );
      final result = retry<void>(() {
        attempts++;
        Error.throwWithStackTrace(offline, trace);
      }).then<Object?>((_) => null, onError: (Object e, StackTrace stack) => (e, stack.toString()));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      expect((attempts, delays, await result), (limit, limit - 1, (offline, trace.toString())));
    });
  }

  for (final failure in <Object>[offline, StateError('bug'), 'invalid']) {
    test('when a ${failure.runtimeType} is ineligible, it should skip scheduling', () async {
      final retry = AsyncRetry(delay: (_) => throw StateError('Unexpected delay'), when: (_) => false);
      await expectLater(
        retry<void>(() => Error.throwWithStackTrace(failure, StackTrace.current)),
        throwsA(same(failure)),
      );
    });
  }

  for (final filter in [true, false]) {
    test('when the ${filter ? "filter" : "delay"} throws, it should preserve that failure', () async {
      final error = Exception('policy');
      final retry = AsyncRetry(when: (_) => filter ? throw error : true, delay: (_) => throw error);
      await expectLater(retry<void>(() => throw offline), throwsA(same(error)));
    });
  }

  for (final limit in [-1, 0]) {
    test('when the limit is $limit, it should diagnose invalid configuration', () {
      expect(() => AsyncRetry(delay: (_) => second, maxAttempts: limit), throwsAssertionError);
    });
  }

  test('when the first attempt succeeds, it should never ask for a delay', () async {
    var delays = 0;
    final retry = AsyncRetry(
      delay: (_) {
        delays++;
        return second;
      },
    );

    await retry(() => 1);

    expect(delays, 0);
  });

  test('when a calculated delay is negative, it should diagnose invalid configuration', () async {
    final retry = AsyncRetry(delay: (_) => -second);
    await expectLater(retry<void>(() => throw offline), throwsAssertionError);
  });

  test('when canceled twice, it should still accept a new operation', () async {
    final retry = AsyncRetry(delay: (_) => second)
      ..cancel()
      ..cancel();
    expect(await retry(() => 42), 42);
  });

  test('when canceled while running, it should ignore late errors and allow reuse', () async {
    final retry = AsyncRetry(delay: (_) => second);
    final gate = Completer<int>();
    final result = retry(() => gate.future).onError<RetryCanceledException>((_, _) => -1);
    retry.cancel();
    gate.completeError(offline);
    expect((await result, await retry(() => 2)), (-1, 2));
  });

  testWidgets('when the filter cancels a retry, it should stop before asking for a delay', (tester) async {
    var delays = 0;
    late final AsyncRetry retry;
    retry = AsyncRetry(
      when: (_) {
        retry.cancel();
        return true;
      },
      delay: (_) {
        delays++;
        return second;
      },
    );

    final result = retry<int>(() => throw offline).onError<RetryCanceledException>((_, _) => -1);
    await tester.pump();

    expect((await result, delays), (-1, 0));
  });

  testWidgets('when the delay callback cancels the retry, it should never start another attempt', (tester) async {
    var attempts = 0;
    late final AsyncRetry retry;
    retry = AsyncRetry(
      delay: (_) {
        retry.cancel();
        return second;
      },
    );

    final result = retry<int>(() {
      attempts++;
      throw offline;
    }).onError<RetryCanceledException>((_, _) => -1);
    await tester.pump();
    await tester.pump(second);

    expect((await result, attempts), (-1, 1));
  });
}
