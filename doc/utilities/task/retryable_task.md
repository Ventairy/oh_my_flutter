# RetryableTask

Give a function a retry policy once and call it with fresh inputs as needed.
For example, retry a document download with the same ID after a timeout.

## Repeat a failed operation

```dart
import 'dart:async';

import 'package:oh_my_flutter/oh_my_flutter.dart';

Future<List<String>> loadDocuments(
  Future<String> Function(String) download,
  List<String> ids,
) {
  final load = RetryableTask(
    download,
    delay: (retry) => Duration(seconds: retry),
    maxAttempts: 3,
    when: (error) => error is TimeoutException,
  );
  return Future.wait(ids.map(load.call));
}
```

Each download starts immediately and retries independently. After a timeout
it waits one second before trying again and two seconds before the final
attempt. Without a limit, eligible failures retry indefinitely. By default
every `Exception` qualifies. Only use operations that are safe to repeat.

## Call a bound function

Use a synchronous or asynchronous function with zero to ten required
positional arguments. Each call returns a future. Adapt named or optional
parameters in a closure. For example, pass
`(String id) => repository.load(id: id)` to bind a named parameter.

Import the full public library to include the call extensions. If you use a
`show` list, include the extension matching the argument count, such as
`TaskCall1` for one argument. Pass `load.call` as a typed callback.

## Cancel outstanding calls

Calls retry independently. Keep a reference to the task to call
`load.cancel()` and settle all outstanding calls with `RetryCanceledException`.
An attempt already running can still have side effects. The task stays usable.

Use [AsyncRetry](../async/async_retry.md) for different callbacks or per-key cancellation.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/RetryableTask-class.html).
