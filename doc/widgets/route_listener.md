# RouteListener

Use `RouteListener` to run actions for a screen as navigation or the app's
lifecycle changes. Provide at least one callback. The listener leaves its child
visible and does not change its layout. Without an enclosing route, it treats
the child as current and settled.

## Start work on entry

Use `onEnter` to load data as a screen opens or becomes current again, such as
when a sheet closes. It runs after the first current frame, even while the
navigation animation is playing. If the route settles immediately, `onEnter`
runs before `onSettled`. Rebuilding the screen or cancelling a back gesture
alone does not count as another entry.

```dart
RouteListener(
  onEnter: loadItems,
  onSettled: showWelcomeTip,
  child: const MyPage(),
)
```

## Refresh on app resume

Use `onResume` to check for changes when the user returns from another app
or a brief interruption. It runs on every transition to the resumed state
while the route is current. Opening a screen in an already active app does
not trigger it. A covered screen skips the event, even after it reappears.

```dart
RouteListener(
  onResume: checkPermissions,
  child: const MyPage(),
)
```

Entry and resume are independent. If both happen in one frame and you supply
the same function for both callbacks, it runs twice. Share pending work in
your handler if a single request is enough.

## Settlement callbacks

```dart
RouteListener(
  onSettled: () => showReadyMessage(),
  onUnsettled: () => dismissReadyMessage(),
  child: const MyPage(),
)
```

`onSettled` runs once after the enclosing route
enters, after a covering route finishes leaving, and after a navigation gesture
is cancelled. `onUnsettled` runs once when that route starts leaving, becomes
covered, or enters a navigation gesture. Disposing the listener does not call either
callback. Dispose resources owned by the surrounding widget in its own lifecycle.

Settlement callbacks run after the current frame, in the order of route-state changes.
Updating the child or callback functions does not replay `onSettled` while the
route remains settled.

For complete API details, see the
[RouteListener API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/RouteListener-class.html).

## Progress callback

Use `onProgressChanged` to start an action partway through entry. For example,
this starts a widget animation once the route reaches 60% of its timeline:

```dart
// Fields and method on the surrounding State class.
final MotionController motionController = MotionController();
bool hasPlayed = false;

void handleProgress(double progress) {
  if (hasPlayed || progress < 0.6) return;
  hasPlayed = true;
  motionController.play();
}

// In build:
RouteListener(
  onProgressChanged: handleProgress,
  child: Motion(
    controller: motionController,
    startup: MotionStartup.skip,
    effect: .rotate(degrees: 360),
    child: const Icon(Icons.refresh),
  ),
)
```

The callback receives the primary route animation's current value after
mounting, then changed values after each frame. Multiple changes within one
frame produce only the latest value. Entry progresses from `0` to `1`; exit
and interactive back gestures can decrease the value. Covering routes do not
contribute progress. A route's easing can make its visual position differ from
its animation timeline.

Use `>=` for thresholds because frames can skip over an exact value. Keep a
guard in your own widget when an action should run only once. Without an
enclosing route or primary animation, progress is `1`.

You can supply `onProgressChanged` alone. Replacing the callback does not replay
the current value; enabling it after it was null reports the current value.
Disposal stops delivery, including any pending value.
