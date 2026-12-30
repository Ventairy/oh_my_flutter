# DebouncedTask

Give a function a delay so only the latest arguments in a burst reach it.
For example, a search field can forward the latest query after typing stops.

## Call with the latest input

Keep the same task across calls. Each call restarts the delay. Both calls
below receive the suggestions for `London`.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

Future<List<List<String>>> suggestions(List<String> names) {
  final search = DebouncedTask(
    (String query) => names.where((name) => name.startsWith(query)).toList(),
    delay: const Duration(milliseconds: 300),
  );
  final first = search('Lon');
  final last = search('London');
  return Future.wait([first, last]);
}
```

Use a synchronous or asynchronous function with zero to ten required
positional arguments. Adapt named or optional inputs in a closure. Import
the full public library, or include the matching extension in a selective
import, such as `TaskCall1` for one argument. Pass `search.call` when a
callback is expected.

## Decide which callers handle the result

Calls made during the delay all receive the final value or error. If only
the newest caller should update the screen or report a failure, call
`search.cancel()` before scheduling the next query and handle
`DebouncerCanceledException` in the superseded calls.

After execution begins, a new call cancels the earlier result by default.
Set `switchLatest: false` to let already running calls finish independently.

Call `search.cancel()` when input is cleared or the owner goes away. Work
already running can still have side effects. Apply results after awaiting
the task and check that the view is still active. The task can be reused.

Use [AsyncDebouncer](../async/async_debouncer.md) to supply a new callback per call.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/DebouncedTask-class.html).
