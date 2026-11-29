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
  final saved = writes.enqueue(save);
  final cleared = writes.enqueue(clear);
  await Future.wait([saved, cleared]);
}
```

Each call returns a future for that task's value or error. A failed task runs
once and the next task can proceed. Inside a running task, awaiting another
task on the same queue would make each wait for the other.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/AsyncQueue-class.html).
