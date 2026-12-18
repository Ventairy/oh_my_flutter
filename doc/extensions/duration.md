# Duration

Use `DurationExtension` to present a span of time in your app’s own words.

## Format the time left

`timeRemaining` chooses the largest whole unit you supply that fits the
duration. Your callbacks choose the wording and return type.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

String waitLabel(Duration remaining) => remaining.timeRemaining(
  onMinutes: (minutes) => '$minutes min',
  onSeconds: (seconds) => '$seconds s',
  onZero: () => 'Ready',
);
```

Only `onSeconds` is required. The example shows 90 minutes as “90 min”.
Add `onHours` to show “1 h” instead. Days are 24 hours.

Positive fractions of a second round up before unit selection. With minutes
enabled, 59.5 seconds displays as one minute and 59 seconds displays as
59 seconds. At zero or below, the result comes from `onZero` if supplied,
otherwise from `onSeconds(0)`.

For a live label that uses all four units, see
[CountdownBuilder.adaptive](../widgets/countdown_builder.md).

[DurationExtension API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/DurationExtension.html)
