import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when several tasks share a queue, it should finish each before starting the next', () async {
    final queue = AsyncQueue();
    final gate = Completer<void>();
    final order = <String>[];
    final first = queue.enqueue(() async {
      order.add('start');
      await gate.future;
      order.add('finish');
    });
    final second = queue.enqueue(() => order.add('second'));
    final third = queue.enqueue(() => order.add('third'));
    await Future<void>.delayed(Duration.zero);
    gate.complete();
    await Future.wait([first, second, third]);
    expect(order, ['start', 'finish', 'second', 'third']);
  });

  test('when tasks return different types, it should return each typed result', () async {
    final queue = AsyncQueue();
    final first = queue.enqueue(() => 7);
    final second = queue.enqueue(() async => 'done');
    expect((await first, await second), (7, 'done'));
  });

  for (final asynchronous in [false, true]) {
    test('when a task fails (async: $asynchronous), it should deliver its error and run the next task', () async {
      final queue = AsyncQueue();
      final error = StateError('failed');
      final failed = queue.enqueue<int>(() => asynchronous ? Future<int>.error(error) : throw error);
      final next = queue.enqueue(() => 7);
      final caught = await failed.then<Object>((value) => value, onError: (Object e) => e);
      expect((caught, await next), (error, 7));
    });
  }

  test('when one queue is busy, it should allow another queue to finish', () async {
    final gate = Completer<void>();
    final blocked = AsyncQueue().enqueue(() => gate.future);
    try {
      await AsyncQueue().enqueue(() => 1);
      expect(gate.isCompleted, isFalse);
    } finally {
      gate.complete();
      await blocked;
    }
  });
}
