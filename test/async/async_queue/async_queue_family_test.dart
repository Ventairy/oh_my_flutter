import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when a saved queue is reused, it should serialize only equal keys', () async {
    final queues = AsyncQueue.family<int>();
    final saved = queues[1];
    await saved(() {});
    final gate = Completer<void>();
    final order = <int>[];
    final first = queues[1](() async {
      await gate.future;
      order.add(1);
    });
    final second = saved(() => order.add(2));
    await queues[2](() => order.add(0));
    gate.complete();
    await Future.wait([first, second]);
    expect(order, [0, 1, 2]);
  });

  test('when a task queues more work, it should stay behind the already queued tasks for that key', () async {
    final queues = AsyncQueue.family<String>();
    final order = <String>[];
    late final Future<void> last;
    final first = queues['file'](() {
      order.add('open');
      last = queues['file'](() => order.add('close'));
    });
    final second = queues['file'](() => order.add('write'));

    await first;
    await second;
    await last;

    expect(order, ['open', 'write', 'close']);
  });
}
