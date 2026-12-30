# AsyncDebouncer

Wait for a pause before running the latest callback. For example, a search
field can request suggestions only after the user stops typing.

## Replace a pending callback

Keep one debouncer for each independent stream of input. Each call restarts
the delay. Calls made during that delay share one future and receive the last
callback's value or error.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

final search = AsyncDebouncer<List<String>>(
  delay: const Duration(milliseconds: 300),
);

Future<List<String>> suggestions(String query, List<String> names) {
  return search(() => names.where((name) => name.startsWith(query)).toList());
}
```

The callback can return a value or a future. To bind the function once and
pass just its arguments on each call, use [DebouncedTask](../task/debounced_task.md).

## Control results already in progress

By default, a new call cancels earlier running results. Their callers receive
`DebouncerCanceledException`. Set `switchLatest: false` if each started
callback should still deliver its own result.

## Cancel outstanding results

Call `search.cancel()` when the input is cleared or its owner is released.
Handle `DebouncerCanceledException` at the call site. Pending callbacks never
start. Running callbacks can finish, but their results are discarded. Stop
the underlying work separately if needed. Later calls are allowed.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/AsyncDebouncer-class.html).
