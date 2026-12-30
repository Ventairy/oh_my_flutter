import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const second = Duration(seconds: 1);

  testWidgets('when equal keys overlap, it should retry each callback independently', (tester) async {
    final retries = AsyncRetry.family<String>(delay: (_) => second);
    var attempts = 0;
    final first = retries['a'](() {
      attempts++;
      if (attempts == 1) throw Exception('offline');
      return 1;
    });
    await tester.pump();
    final secondCall = retries['a'](() => 'other');
    await tester.pump(second);
    expect((await first, await secondCall, attempts), (1, 'other', 2));
  });

  for (final all in [false, true]) {
    testWidgets('when canceling ${all ? "all" : "one key"}, it should stop matching running and delayed calls', (
      tester,
    ) async {
      final retries = AsyncRetry.family<int>(delay: (_) => second);
      final saved = retries[1];
      final gate = Completer<int>();
      var attempts = 0;
      final waiting = saved<int>(() {
        attempts++;
        throw Exception();
      }).onError<RetryCanceledException>((_, _) => -1);
      final active = retries[1](() => gate.future).onError<RetryCanceledException>((_, _) => -1);
      final other = retries[2](() => gate.future).onError<RetryCanceledException>((_, _) => -1);
      await tester.pump();
      if (all) {
        retries.cancelAll();
      } else {
        retries[1].cancel();
      }
      gate.complete(2);
      await tester.pump(second);
      expect(
        (await waiting, await active, await other, attempts, await saved(() => 4)),
        (-1, -1, all ? -1 : 2, 1, 4),
      );
    });
  }

  test('when a canceled call finishes late, it should preserve cancellation of its replacement', () async {
    final retries = AsyncRetry.family<int>(delay: (_) => second);
    final saved = retries[1]..cancel();
    final old = Completer<int>();
    final current = Completer<int>();
    final first = saved(() => old.future).onError<RetryCanceledException>((_, _) => -1);
    saved.cancel();
    final next = retries[1](() => current.future).onError<RetryCanceledException>((_, _) => -2);
    old.complete(1);
    await Future<void>.delayed(Duration.zero);
    saved.cancel();
    current.complete(2);
    expect((await first, await next), (-1, -2));
  });

  test('when different keys retry, it should number retries from one for each key', () async {
    final retryNumbers = <int>[];
    final retries = AsyncRetry.family<int>(
      delay: (number) {
        retryNumbers.add(number);
        return Duration.zero;
      },
    );
    final started = <int>{};

    await Future.wait([
      for (final key in [1, 2])
        retries[key]<void>(() {
          if (started.add(key)) throw Exception('offline');
        }),
    ]);

    expect(retryNumbers, [1, 1]);
  });
}
