import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when an attempt fails, it should retry with the same arguments', (tester) async {
    final calls = <(String, int)>[];
    final load = RetryableTask<Future<int> Function(String, int)>((id, version) async {
      calls.add((id, version));
      if (calls.length == 1) throw Exception('offline');
      return version;
    }, delay: (_) => const Duration(seconds: 2));

    final response = load('abc', 2);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    await response;
    expect(calls, [('abc', 2), ('abc', 2)]);
  });

  test('when a synchronous operation keeps failing, it should respect the attempt limit', () async {
    final error = Exception('unavailable');
    var attempts = 0;
    int read() {
      attempts++;
      throw error;
    }

    final load = RetryableTask(read, delay: (_) => Duration.zero, maxAttempts: 2);
    final result = await load().onError<Exception>((e, _) => identical(e, error) ? -1 : 0);
    expect((attempts, result), (2, -1));
  });

  test('when the failure is excluded, it should propagate without scheduling a retry', () async {
    final failure = Exception();
    final load = RetryableTask(
      () => Future<int>.error(failure),
      delay: (_) => throw StateError('Unexpected delay'),
      when: (_) => false,
    );
    await expectLater(load(), throwsA(same(failure)));
  });

  test('when canceled, it should stop every active call and allow a new one', () async {
    final gate = Completer<void>();
    final load = RetryableTask<Future<int> Function(int)>((id) async {
      await gate.future;
      return id;
    }, delay: (_) => Duration.zero);
    final first = load(1).onError<RetryCanceledException>((_, _) => -1);
    final second = load(2).onError<RetryCanceledException>((_, _) => -2);
    load.cancel();
    gate.complete();

    expect((await first, await second, await load(3)), (-1, -2, 3));
  });
}
