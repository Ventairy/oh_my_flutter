import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/src/async/async_slot/async_slot.dart';

void main() {
  test('when selecting an idle key, it should leave the family empty', () {
    final entries = <String, int>{};
    AsyncSlot.keyed(entries: entries, key: 'file');
    expect(entries, isEmpty);
  });

  test('when clearing the last value, it should release that key and keep the others active', () {
    final entries = <String?, int>{null: 1, 'file': 2};
    AsyncSlot.keyed(entries: entries, key: null).value = null;
    expect(entries, {'file': 2});
  });

  test('when a cleared key becomes active again, it should be visible through a saved slot', () {
    final entries = <String, int>{'file': 1};
    final saved = AsyncSlot.keyed(entries: entries, key: 'file')..value = null;
    AsyncSlot.keyed(entries: entries, key: 'file').value = 2;
    expect(saved.value, 2);
  });
}
