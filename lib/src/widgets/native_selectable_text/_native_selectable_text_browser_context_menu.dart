part of 'native_selectable_text.dart';

final class _NativeSelectableTextBrowserContextMenu {
  new _();

  static final instance = _NativeSelectableTextBrowserContextMenu._();

  final Set<Object> _leases = Set<Object>.identity();
  final _operations = AsyncQueue();
  bool _restoreWhenIdle = false;

  void acquire(Object lease) {
    if (!kIsWeb || !_leases.add(lease) || _leases.length != 1) {
      return;
    }
    if (BrowserContextMenu.enabled) {
      _restoreWhenIdle = true;
    }
    _operations.enqueue(() async {
      if (_leases.isNotEmpty && BrowserContextMenu.enabled) {
        await BrowserContextMenu.disableContextMenu();
      }
    }).ignore();
  }

  void release(Object lease) {
    if (!kIsWeb || !_leases.remove(lease) || _leases.isNotEmpty) {
      return;
    }
    _operations.enqueue(() async {
      if (_leases.isEmpty && _restoreWhenIdle) {
        if (!BrowserContextMenu.enabled) {
          await BrowserContextMenu.enableContextMenu();
        }
        if (_leases.isEmpty) {
          _restoreWhenIdle = false;
        }
      }
    }).ignore();
  }
}
