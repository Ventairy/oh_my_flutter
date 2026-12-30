# AsyncQueue

Use one queue for operations that share a resource and must finish in order.
For example, a delete requested during a save can wait for the save to finish.
Give unrelated resources their own queues so they can progress independently.

## Enqueue a task

Pass a callback so the queue can start the work when its turn arrives.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

final writes = AsyncQueue();

Future<void> saveThenClear({
  required Future<void> Function() save,
  required Future<void> Function() clear,
}) async {
  final saved = writes(save);
  final cleared = writes(clear);
  await Future.wait([saved, cleared]);
}
```

Each call returns a future for that task's value or error. In this example,
`clear` runs even if `save` fails. If a second step requires the first to
succeed, await both steps in order inside a single queued callback.

Avoid awaiting work queued behind the current callback. Neither operation
could finish.

## Order tasks by resource

Use a stable key for each resource. Writes to the same document wait for
one another. Different documents can save at the same time.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

final documentWrites = AsyncQueue.family<String>();

Future<void> save(String id, Future<void> Function() write) =>
    documentWrites[id](write);
```

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/AsyncQueue-class.html).
