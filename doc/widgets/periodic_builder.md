# PeriodicBuilder

Use `PeriodicBuilder` to refresh a small part of the screen at regular
intervals. The content appears immediately. Choose a positive `interval`
and read the latest value inside `builder`.

## Align updates with a date

For example, a post that is two minutes and fifty seconds old should show
three minutes in ten seconds. Set `anchor` to the posting time so each
update falls on a whole minute of the post’s age.

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

Widget postAge(DateTime postedAt) {
  return PeriodicBuilder(
    interval: const Duration(minutes: 1),
    anchor: postedAt,
    builder: (context) => Text(
      postedAt.timeAgo(
        onNow: () => 'Just now',
        onMinutesAgo: (minutes) => '$minutes min ago',
        fallback: .finer,
      ),
    ),
  );
}
```

Omit `anchor` to wait a full interval before the first scheduled update.
If the current time already falls on a boundary, the next update is one
interval away.

Updates pause while the app is in the background or an ancestor disables
`TickerMode`. When updates resume, the builder runs immediately. Flutter can
also rebuild the content for other reasons, so keep side effects out of the
builder.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/PeriodicBuilder-class.html).
