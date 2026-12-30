import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when a token changes, it should repeat only the reads sharing that token', () async {
    final token = InvalidationToken();
    var items = 0;
    var count = 0;
    var other = 0;
    final loadItems = InvalidatableTask(() => ++items, token: token);
    final loadCount = InvalidatableTask(() => ++count, token: token);
    final loadOther = InvalidatableTask(() => ++other, token: InvalidationToken());

    final reads = [loadItems(), loadCount(), loadOther()];
    token.invalidate();
    expect(await Future.wait(reads), [2, 2, 1]);
  });

  test('when a task is invalidated directly, it should leave sibling reads alone', () async {
    final token = InvalidationToken();
    var items = 0;
    var count = 0;
    final loadItems = InvalidatableTask(() => ++items, token: token);
    final loadCount = InvalidatableTask(() => ++count, token: token);
    final reads = [loadItems(), loadCount()];
    loadItems.invalidate();
    expect(await Future.wait(reads), [2, 1]);
  });
}
