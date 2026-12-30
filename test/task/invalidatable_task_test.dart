import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when invalidated while idle, it should start only once on the next call', () async {
    var calls = 0;
    final load = InvalidatableTask(() => ++calls)..invalidate();
    expect(await load(), 1);
  });

  for (final fails in [false, true]) {
    test(
      'when a stale attempt ${fails ? "fails" : "succeeds"}, it should repeat once with the same arguments',
      () async {
        final first = Completer<String>();
        final calls = <String>[];
        final load = InvalidatableTask<Future<String> Function(String)>((key) async {
          calls.add(key);
          if (calls.length == 1) return await first.future;
          return 'current';
        });

        final response = load('abc');
        load
          ..invalidate()
          ..invalidate();
        if (fails) {
          first.completeError(Exception('obsolete'));
        } else {
          first.complete('obsolete');
        }
        expect([await response, ...calls], ['current', 'abc', 'abc']);
      },
    );
  }

  test('when the second attempt is also invalidated, it should wait for a current result', () async {
    var calls = 0;
    late final InvalidatableTask<int Function()> load;
    load = InvalidatableTask(() {
      if (++calls < 3) load.invalidate();
      return calls;
    });
    expect(await load(), 3);
  });

  test('when a current attempt fails, it should preserve the error and its original stack', () async {
    final error = StateError('current');
    final stack = StackTrace.current;
    var calls = 0;
    int read() {
      if (++calls == 1) throw Exception('stale');
      Error.throwWithStackTrace(error, stack);
    }

    final load = InvalidatableTask(read);
    final response = load();
    load.invalidate();
    final failure = await response.then<Object>(
      (value) => value,
      onError: (Object e, StackTrace s) => (e, s.toString()),
    );
    expect(failure, (error, stack.toString()));
  });

  test('when concurrent reads are invalidated, it should repeat each with its own arguments', () async {
    final attempts = <String, int>{};
    final load = InvalidatableTask<int Function(String)>(
      (key) => attempts.update(key, (n) => n + 1, ifAbsent: () => 1),
    );
    final a = load('a');
    final b = load('b');
    load.invalidate();
    final c = load('c');
    expect((await a, await b, await c), (2, 2, 1));
  });
}
