import 'package:meta/meta.dart';

part '_keyed_async_slot.dart';

/// Holds active work for one operation or one key in a family.
@internal
final class AsyncSlot<T extends Object> {
  /// Looks up [key] on each access so saved members stay valid across idle periods.
  static AsyncSlot<V> keyed<K, V extends Object>({required Map<K, V> entries, required K key}) =>
      _KeyedAsyncSlot(entries: entries, key: key);

  /// Clearing this value also releases the key from its family.
  T? value;
}
