# AsyncJoin

Let callers share work that is already underway. For example, two screens
can request the same document and receive the result of a single download.

## Join an operation

Keep the join on the object that owns the work. The first caller supplies
the callback and its arguments. Overlapping calls return the same future,
including any error. Once it settles, the next call starts fresh.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

const location = DeviceLocation();
final coordinates = AsyncJoin<DeviceLocationCoordinates>();

Future<DeviceLocationCoordinates> locate({bool requestPermission = false}) =>
    coordinates(() => location.getCurrentCoordinates(
      requestPermission: requestPermission,
    ));
```

If `locate()` starts first, a concurrent `locate(requestPermission: true)`
waits for that lookup. It cannot change whether the first call prompts.

## Share work by key

Use a family when different requests can run at once. Include every input
that changes which result a caller can use. For example, two readers can
share a document download if they requested the same language.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

final downloads = AsyncJoin.family<({String id, String language}), String>();

Future<String> readDocument({
  required String id,
  required String language,
  required Future<String> Function(String, String) download,
}) {
  return downloads[(id: id, language: language)](
    () => download(id, language),
  );
}
```

Keep equality and hash codes stable while work runs. A callback must never
wait for its own shared future.

## Check for work without starting it

Read `coordinates.pending` or `downloads[key].pending` to get the current
future or `null` when idle. For example, a screen can wait for a download
another screen started.

Creating a new join for a new session lets the old work finish independently.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/AsyncJoin-class.html).
