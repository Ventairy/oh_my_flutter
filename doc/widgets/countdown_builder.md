# CountdownBuilder

Use `CountdownBuilder` to show how much time remains before an action becomes
available, an offer ends, or an event begins. The builder receives the
remaining time as a `Duration` immediately and on each update.

## Follow the largest whole unit

`CountdownBuilder.adaptive` updates when the count or unit changes across
days, hours, minutes and seconds. At 1 hour and 10 seconds the label below
shows “1 h”. After 11 seconds it changes to “59 min”.

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

Widget eventCountdown(DateTime start) => CountdownBuilder.adaptive(
  endsAt: start,
  builder: (context, remaining) => Text(
    remaining.timeRemaining(
      onDays: (n) => '$n d',
      onHours: (n) => '$n h',
      onMinutes: (n) => '$n min',
      onSeconds: (n) => '$n s',
      onZero: () => 'Starting now',
    ),
  ),
);
```

Use all four units with [timeRemaining](../extensions/duration.md) to match
these updates. If your label shows total seconds even when hours remain,
choose a fixed one-second interval so the label stays current.

## Choose a fixed interval

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

Widget resendCountdown(DateTime resendAvailableAt) {
  return CountdownBuilder(
    endsAt: resendAvailableAt,
    updateInterval: const Duration(seconds: 1),
    builder: (context, remaining) {
      if (remaining == Duration.zero) return const Text('Ready to resend');
      final seconds = remaining.timeRemaining(onSeconds: (n) => n);
      return Text('Resend in $seconds s');
    },
  );
}
```

The interval is measured backward
from the deadline, so separate widgets can show the same countdown even when
they appear at different times. Choose how to display the supplied duration.

## Respond when time runs out

An optional `onComplete` callback runs once after the countdown displays zero
for a deadline that was active while mounted. A deadline already reached when
supplied displays zero immediately. When the app resumes, the countdown catches
up and completes if its active deadline passed in the background.

[CountdownBuilder API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/CountdownBuilder-class.html)
