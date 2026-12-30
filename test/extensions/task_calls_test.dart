import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when passed as a callback, it should retain the bound signature and nullable result', () async {
    Future<String?> find(({int id, String? name}) user, List<int> ids) async {
      return ids.contains(user.id) ? user.name : null;
    }

    final lookup = InvalidatableTask(find);
    final callback = lookup.call;
    expect(await callback((id: 3, name: 'Lee'), [3]), 'Lee');
  });

  test('when given a void method, it should complete after the side effect', () async {
    final values = <int>[];
    final append = RetryableTask(values.add, delay: (_) => Duration.zero);
    await append(7);
    expect(values, [7]);
  });

  test('when a task takes no arguments, it should return its inferred result', () async {
    final read = InvalidatableTask(() async => 7);
    expect(await read(), 7);
  });

  test('when an argument is a function, it should forward it unchanged', () async {
    final run = InvalidatableTask((int Function() value) => value());
    expect(await run(() => 5), 5);
  });

  test('when a task takes three arguments, it should retain mixed types', () async {
    (int, String?, bool) details(int id, String? name, bool active) => (id, name, active);
    final read = InvalidatableTask(details);
    expect(await read(8, null, true), (8, null, true));
  });

  test('when a task takes four arguments, it should preserve their order', () async {
    List<int> collect(int a, int b, int c, int d) => [a, b, c, d];
    final read = InvalidatableTask(collect);
    expect(await read(1, 2, 3, 4), [1, 2, 3, 4]);
  });

  test('when a task takes five arguments, it should preserve their order', () async {
    List<int> collect(int a, int b, int c, int d, int e) => [a, b, c, d, e];
    final read = InvalidatableTask(collect);
    expect(await read(1, 2, 3, 4, 5), [1, 2, 3, 4, 5]);
  });

  test('when a task takes six arguments, it should preserve their order', () async {
    List<int> collect(int a, int b, int c, int d, int e, int f) => [a, b, c, d, e, f];
    final read = InvalidatableTask(collect);
    expect(await read(1, 2, 3, 4, 5, 6), [1, 2, 3, 4, 5, 6]);
  });

  test('when a task takes seven arguments, it should preserve their order', () async {
    List<int> collect(int a, int b, int c, int d, int e, int f, int g) => [a, b, c, d, e, f, g];
    final read = InvalidatableTask(collect);
    expect(await read(1, 2, 3, 4, 5, 6, 7), [1, 2, 3, 4, 5, 6, 7]);
  });

  test('when a task takes eight arguments, it should preserve their order', () async {
    List<int> collect(int a, int b, int c, int d, int e, int f, int g, int h) => [a, b, c, d, e, f, g, h];
    final read = InvalidatableTask(collect);
    expect(await read(1, 2, 3, 4, 5, 6, 7, 8), [1, 2, 3, 4, 5, 6, 7, 8]);
  });

  test('when a task takes nine arguments, it should preserve their order', () async {
    List<int> collect(int a, int b, int c, int d, int e, int f, int g, int h, int i) => [a, b, c, d, e, f, g, h, i];
    final read = InvalidatableTask(collect);
    expect(await read(1, 2, 3, 4, 5, 6, 7, 8, 9), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
  });

  test('when a task takes ten arguments, it should preserve their order', () async {
    List<int> collect(int a, int b, int c, int d, int e, int f, int g, int h, int i, int j) => [
      a,
      b,
      c,
      d,
      e,
      f,
      g,
      h,
      i,
      j,
    ];
    final read = InvalidatableTask(collect);
    expect(await read(1, 2, 3, 4, 5, 6, 7, 8, 9, 10), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
  });
}
