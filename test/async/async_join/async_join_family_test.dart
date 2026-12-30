import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when equal keys overlap, it should return the same future', () async {
    final joins = AsyncJoin.family<({int id}), int>();
    final gate = Completer<int>();
    final first = joins[(id: 1)](() => gate.future);
    final second = joins[(id: 1)](() => 2);
    gate.complete(1);
    await first;
    expect(second, same(first));
  });

  test('when a key is reused, it should coordinate old and new views independently of other keys', () async {
    final joins = AsyncJoin.family<String, int>();
    final saved = joins['a'];
    await saved(() => 1);
    final idle = saved.pending;
    final gate = Completer<int>();
    final active = joins['a'](() => gate.future);
    final other = await joins['b'](() => 2);
    final joined = saved(() => 3);
    gate.complete(4);
    expect((idle, other, identical(active, joined), await active, saved.pending), (null, 2, true, 4, null));
  });

  test('when starting again after a failure, it should expose only the replacement through pending', () async {
    final joins = AsyncJoin.family<String, void>();
    final upload = joins['photo'];
    await upload(() => throw Exception()).catchError((Object _) {});

    final replacement = joins['photo'](() {});
    final pending = upload.pending;
    await replacement;

    expect(pending, same(replacement));
  });
}
