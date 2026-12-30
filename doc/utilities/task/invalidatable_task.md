# InvalidatableTask

Repeat a read when something changes while the result is on its way.
For example, a list request made before a deletion may contain the deleted
item. Invalidate the request after the deletion succeeds.

## Wait for a current result

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

final names = <String>['Mina', 'Sasha'];

final load = InvalidatableTask(() async => List.of(names));

void removeName(String name) {
  if (names.remove(name)) load.invalidate();
}
```

If you call `removeName` while `load()` is running and a name is removed,
the original caller keeps waiting. The task discards the outdated value
or error and repeats the read with the same arguments. Several changes
during one attempt cause one repeat. Calls run independently.

An idle task stays idle. Invalidation cannot change an already delivered
result. Call `await load()` when you need a fresh list after an earlier read
has finished. Errors from a current attempt retain their original stack trace.

## Choose a safe operation

Use a repeatable function with zero to ten required positional arguments.
Adapt named or optional inputs with a closure. Keep side effects outside
the read. Check that the request still belongs to the current owner before
starting more work and before applying its result.

Import the full public library or include the extension matching the argument
count, such as `TaskCall0` for no arguments. Use `load.call` as a callback.

Use an [InvalidationToken](invalidation_token.md) to invalidate several reads
together. Calling `load.invalidate()` affects only that task.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/InvalidatableTask-class.html).
