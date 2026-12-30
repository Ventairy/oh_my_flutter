# InvalidationToken

Keep related reads current when one change can affect several results.
For example, a deleted item can affect a list and the count displayed above it.

## Share a change across reads

```dart
import 'dart:async';

import 'package:oh_my_flutter/oh_my_flutter.dart';

final changes = InvalidationToken();
final items = <String>[];

final names = InvalidatableTask(() async => List.of(items), token: changes);
final count = InvalidatableTask(() async => items.length, token: changes);

Future<(List<String>, int)> readBoth() => (names(), count()).wait;

void addItem(String item) {
  items.add(item);
  changes.invalidate();
}
```

Call `changes.invalidate()` when the data changes. Each active read repeats
after its current attempt finishes. Already completed reads stay complete.
Idle tasks wait for their next call.

## Limit the scope of a change

Use separate tokens for independent groups. To refresh only one active task,
call its own [invalidate](invalidatable_task.md) method. Keep the token for
future changes to the same group.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/InvalidationToken-class.html).
