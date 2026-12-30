part of 'async_slot.dart';

final class _KeyedAsyncSlot<K, T extends Object> implements AsyncSlot<T> {
  new({required this._entries, required this._key});

  final Map<K, T> _entries;
  final K _key;

  @override
  T? get value => _entries[_key];

  @override
  set value(T? next) {
    if (next == null) {
      _entries.remove(_key);
      return;
    }
    _entries[_key] = next;
  }
}
