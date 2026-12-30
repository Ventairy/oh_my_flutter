# AsyncRetry

Repeat work that is safe to try again, such as downloading a file after
a connection drops. Each call has its own result and retry schedule.

## Retry an operation

Pass a callback that starts a fresh operation each time. The first attempt
starts immediately. This example allows two retries after the initial call.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

final retries = AsyncRetry(
  delay: (_) => const Duration(seconds: 2),
  maxAttempts: 3,
);

Future<String> download(Future<String> Function() fetch) => retries(fetch);
```

By default, every `Exception` is retried indefinitely. Set `when` to select
recoverable exceptions. Other failures, including errors thrown by the
filter or delay callback, reach the caller immediately.

## Choose a delay

The `delay` callback receives the retry number, starting at one. Ignore it
with `(_)` for a fixed wait, as above. Use `(n) => Duration(seconds: n)` to
wait one second before the first retry, two before the next, and so on.
Return a nonnegative duration. Zero resumes on a later event loop turn.

## Cancel work by key

Use `AsyncRetry.family` with a stable key for each resource. Each call has
its own retry count, even on the same key. To let callers wait for one retry
cycle per key, place the retry inside [AsyncJoin](async_join.md).

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

final retries = AsyncRetry.family<String>(
  delay: (_) => const Duration(seconds: 2),
);
final uploads = AsyncJoin.family<String, void>();

Future<void> upload(String id, Future<void> Function() send) =>
    uploads[id](() => retries[id](send));

void stop(String id) => retries[id].cancel();
```

Use `cancel()` to stop current attempts or `cancelAll()` to stop every key.
Callers receive `RetryCanceledException`. An operation already running can
still have side effects. Cancel the underlying request separately if needed.
You can start new attempts after cancellation.

Use [RetryableTask](../task/retryable_task.md) to keep one function with its policy.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/AsyncRetry-class.html).
