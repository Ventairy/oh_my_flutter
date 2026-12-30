import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when idle, it should expose no pending work', () {
    expect(AsyncJoin<int>().pending, isNull);
  });

  test('when the callback reenters join, it should already see the shared future', () async {
    final join = AsyncJoin<int>();
    late final Future<int> nested;
    final first = join(() {
      nested = join(() => 2);
      return 1;
    });
    expect(
      (identical(first, nested), identical(join.pending, first), await first, join.pending),
      (true, true, 1, null),
    );
  });

  test('when an operation returns null, it should allow another call', () async {
    final join = AsyncJoin<int?>();
    expect((await join(() => null), await join(() => 2)), (null, 2));
  });

  for (final asynchronous in [false, true]) {
    test('when work fails (async: $asynchronous), it should share the failure and release the operation', () async {
      final join = AsyncJoin<int>();
      final error = Exception();
      final first = join(() => asynchronous ? Future<int>.error(error) : throw error);
      final second = join(() => 1);
      final caught = await first.then<Object>((value) => value, onError: (Object failure) => failure);
      expect((identical(first, second), caught, await join(() => 2)), (true, error, 2));
    });
  }
}
