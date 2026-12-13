# AsyncLeadBuilder

Use `AsyncLeadBuilder` to let a user start an action once and try again
after it finishes. Each builder works independently, even when two builders
use the same action.

## Prevent repeated submissions

Pass `run` directly to a button and use `isRunning` to show progress.
In this example, the button stays disabled while saving. Passing null for
`saveChanges` also disables the button without showing progress.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

Widget saveButton(Future<void> Function()? saveChanges) {
  return AsyncLeadBuilder(
    action: saveChanges,
    builder: (context, run, isRunning) {
      return FilledButton(
        onPressed: run,
        child: Text(isRunning ? 'Saving…' : 'Save'),
      );
    },
  );
}
```

Return the future from your action so the builder knows when the work ends.
Synchronous actions run immediately without triggering a progress update.
If a second tap arrives before the button updates, its call completes
immediately and no work is queued.

## Handle completion and errors

Await `run()` when you need to respond to completion. Both synchronous
exceptions and asynchronous failures reach the caller through the returned
future. Handle expected errors in your action or catch them when awaiting
`run()`. After success or failure, the user can try again if an action is
available.

Changing or removing the action leaves pending work running. Once it finishes,
the latest action becomes available. Removing the widget also lets the current
work finish, and any saved callback from that widget stops accepting new work.

See the [AsyncLeadBuilder API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/AsyncLeadBuilder-class.html).
