import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const delay = Duration(milliseconds: 300);

  testWidgets('when calls overlap during the delay, it should use only the latest arguments', (tester) async {
    final calls = <String>[];
    final search = DebouncedTask<Future<int> Function(String, int)>((query, limit) async {
      calls.add(query);
      return limit;
    }, delay: delay);

    final first = search('old', 1);
    await tester.pump(const Duration(milliseconds: 200));
    final second = search('new', 2);
    await tester.pump(delay);

    expect([await first, await second, ...calls], [2, 2, 'new']);
  });

  testWidgets('when a method returns void, it should complete after the latest call runs', (tester) async {
    final saved = <String>[];
    final save = DebouncedTask(saved.add, delay: delay);
    final pending = Future.wait<void>([save('draft'), save('final')]);
    await tester.pump(delay);
    await pending;

    expect(saved, ['final']);
  });

  testWidgets('when canceled before the delay, it should let the next call start fresh', (tester) async {
    final search = DebouncedTask(int.parse, delay: delay);
    final canceled = search('1').onError<DebouncerCanceledException>((_, _) => -1);
    search.cancel();
    final current = search('2');
    await tester.pump(delay);
    expect((await canceled, await current), (-1, 2));
  });

  testWidgets('when a new search starts, it should discard a late failure from the previous one', (tester) async {
    final old = Completer<String?>();
    final search = DebouncedTask<Future<String?> Function(String)>(
      (query) => query == 'old' ? old.future : Future.value(),
      delay: delay,
    );
    final first = search('old').onError<DebouncerCanceledException>((_, _) => 'canceled');
    await tester.pump(delay);
    final second = search('new');
    old.completeError(Exception('stale'));
    await tester.pump(delay);
    expect((await first, await second), ('canceled', null));
  });

  testWidgets('when switchLatest is disabled, it should deliver both running results', (tester) async {
    final old = Completer<int>();
    final load = DebouncedTask<Future<int> Function(int)>(
      (value) => value == 1 ? old.future : Future.syncValue(value),
      delay: delay,
      switchLatest: false,
    );
    final first = load(1);
    await tester.pump(delay);
    final second = load(2);
    await tester.pump(delay);
    old.complete(1);
    expect((await first, await second), (1, 2));
  });
}
