# oh_my_flutter

[![CI][ci-badge]][ci]
[![License: MIT][license-badge]][license]
[![pub package][pub-badge]][pub]

Reusable Flutter tools for animations, gestures, loading states, device
features, networking, and other common application tasks.

## Installation

Requires Flutter 3.50 or newer and Dart 3.14 or newer. Android requires API 26
(Android 8.0) or newer.

Add the latest compatible release from pub.dev:

```console
flutter pub add oh_my_flutter
```

Import the public library wherever you need it:

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';
```

## Documentation

- Read the repository [consumer guides][guides] for setup, usage, configuration,
  and constraints.
- Read the generated [API reference][api] for exhaustive contracts and defaults.
- Run the complete public-API [example][example].

## Quick start

This example starts with an accent color, makes it lighter, produces a hex
color value, and converts it to the OKLCH color model:

```dart
import 'dart:ui';
import 'package:oh_my_flutter/oh_my_flutter.dart';

final accent = const Color(0xFFFF4A4B);
final lighterAccent = accent.lighten(0.12);
final hex = lighterAccent.toHex();
final oklch = lighterAccent.toOklch();
```

## Extensions

See the [extension guides][extension-guides] for usage examples, available
options, and constraints.

### DateTime relative time

`DateTime.timeAgo` turns a date and time into a relative value such as “now” or
“5 minutes ago.” The application supplies the wording, so it can localize the
result for its users.

### Duration formatting

`Duration.timeRemaining` lets your app describe a wait in its own words.
For example, it can show “2 hours” for a long wait and “Ready” when it ends.

### Color transformations

`ColorExtension` adds convenient operations to Flutter colors. It can make a
color lighter or darker, produce a hexadecimal color value, and begin an OKLCH
conversion.

### Double validation

`DoubleExtension` adds convenient operations to Flutter doubles.

### OKLCH colors

OKLCH is a color model designed to make visual color adjustments more
predictable. `Oklch` describes a color by its perceived lightness, intensity,
and hue, and converts between OKLCH and Flutter colors.

### String classification

`StringExtension` adds convenient operations to Dart strings. It can do things
such as checking contact details before submitting a form or determining
whether a value contains only digits.

### Velocity classification

`VelocityExtension` detects whether a completed drag was a fast swipe and
identifies its direction. Applications can use that result to decide whether
to dismiss, navigate, or complete another gesture.

## Widgets

See the [widget guides][widget-guides] for usage examples, available options,
and constraints.

### AnimationStatusBuilder

Update part of a screen when an animation starts, reverses or finishes.
For example, a panel can start accepting taps when it finishes sliding
into view, without rebuilding the button on every frame.

### AsyncLeadBuilder

`AsyncLeadBuilder` ignores repeated attempts to start an action while it runs.
For example, it can disable a Save button and show “Saving…” until the
request finishes.

### ControlledVisibility

`ControlledVisibility` shows or hides a user-interface element on command. The
change can happen immediately or with an animation, and hidden content can
either stay loaded or be removed.

### VisibilityListener

`VisibilityListener` tells you when a widget comes into view or leaves it.
For example, it can start a preview when you scroll to it and pause it
when you scroll past.

### CountdownBuilder

`CountdownBuilder` updates your interface with the time remaining before a
deadline. For example, `CountdownBuilder.adaptive` can show the days until
an event starts and switch to hours, minutes and seconds as it approaches.

### PeriodicBuilder

`PeriodicBuilder` refreshes part of a screen at regular intervals. For example,
it can update a post’s age each time another minute passes since publication.

### ProgressiveImage

`ProgressiveImage` shows the best available version of a picture while the
preferred one loads. For example, it can enlarge a profile thumbnail already
on screen and replace it instantly when the full photo arrives. Only the
preferred version can start a new request.

### Contour

`Contour` follows a widget's visible edges with a colored border. It can do
things such as give text a contrasting white outline and a soft shadow while
keeping the text visible and interactive. Inner spaces shrink as the outline
expands; they close when its edges meet. Expansion and shadows are optional.

### InteractiveSwipeDismiss

`InteractiveSwipeDismiss` lets a user drag a widget, such as a page or card,
away to dismiss it. The application decides whether to accept the dismissal or
restore the widget, and can choose the drag direction and active handle area.

### Morph

A morphing transition makes the same visual appear to move and reshape smoothly
between two positions, layouts, or screens.

#### Morph

`Morph` creates that transition between matching widgets. It automatically
adapts supported content and can do things such as expand a card into its
details on another screen, including destinations that keep moving. It can
also blend two complete widgets as they move using a Swap effect.

#### MorphDescendant

`MorphDescendant` controls how one selected part inside a `Morph` participates
in the transition. That part can remain live, appear as a captured image, or
stay hidden while the transition runs.

### Motion

`Motion` applies reusable visual treatments to widgets without changing their
layout. It can do things such as make a card break into drifting pieces while
shrinking, or gently shake an icon. Use a timed effect for a single animation
or repeating cycle. Use `Motion.continuous` to keep moving while a condition
holds, such as spinning a refresh icon while data loads.

### Swap

`Swap` animates the change from one widget to another. It can do things such
as shrink a save icon and bring a loading indicator into focus in its place.
You can also define how each widget enters and leaves.

### TextMotion

`TextMotion` animates each visible character in a short piece of text. It uses
the timed effects from `Motion` and can stagger them so neighboring characters
start at different times.

### Marquee

A marquee is a continuously scrolling row of content shown through a limited
visible area. `Marquee` moves an ordered set of widgets in a chosen direction
and can repeat it as one strip or as a gapless loop.

### PauseAnimations

`PauseAnimations` temporarily pauses animations in one section of the user
interface. It is useful when that content is hidden, inactive, or should wait
before it starts moving.

### SafeAreaObserver

`SafeAreaObserver` measures how much of a surface reaches unsafe screen edges
without moving its content. It can do things such as tell a scrolling panel
how much room to reserve around a device cutout. Its `SafeAreaObserverHandle`
provides local insets and change notifications.

### Group

`Group` connects widgets that belong together without changing their layout.
It can do things such as measure a card and its separately placed controls,
capture them in one image, or carry them together through a Morph transition.
Share a `GroupLink` between members; use `zIndex` to order their snapshot.

### MaybeSafeArea

`MaybeSafeArea` keeps moving, floating, or scrolling content away from unsafe
screen edges, such as notches, rounded corners, and system interface areas. It
adds protection only when the content reaches an enabled edge. A
`MaybeSafeAreaHandle` lets other widgets observe its adjusted bounds, for
example to refresh related content when the protected widget moves.

### NativeSelectableText

`NativeSelectableText` keeps text rendering and selection in Flutter while
showing native selection menus on Android, iOS, macOS, Windows, and Linux, with
an adaptive Flutter fallback elsewhere.

### SnapList

`SnapList` builds swipeable feeds and carousels that settle on one item after
each swipe. It can do things such as show a TikTok-style vertical feed with
full-screen items that fade in as you swipe, or a horizontal gallery with
different arrival and departure effects. Supply a small list of children or
build a larger feed lazily, with optional trailing content for loading feedback
or an end message. Your app supplies the content, styling, and any video
playback.

### Sequence

`Sequence` presents one step at a time in an ordered flow, such as onboarding
or a multi-step form. The application can move forward, backward, or directly
to a step, with optional transition animations.

### RouteSettled

`RouteSettled` shows controls only when the current screen has finished entering
and is not being covered or moved by navigation. This can keep buttons and
headers out of view during page transitions or back-swipe gestures.

### RouteListener

`RouteListener` runs callbacks as a screen becomes ready or starts moving away,
while leaving its content unchanged. It can, for example, show a message after
a page transition and dismiss it when another page opens.

### Skeleton

A skeleton is a temporary loading placeholder that shows the shape of the
expected interface while real content is still loading. `Skeleton` creates
those neutral shapes from an existing widget layout and can display them as a
static placeholder or with fade and shimmer effects.
An optional switch transition can crossfade between the loading shapes and
content, or use a custom animation when loading starts or finishes.

## Networking

See the [networking guides][networking-guides] for setup instructions, usage
examples, and failure behavior.

### Offline Dio errors

`OfflineErrorDioInterceptor` helps applications distinguish a likely loss of
internet access from other HTTP request failures produced by Dio. Callers can
detect the resulting offline error and show an appropriate message or recovery
action.

### Interrupted Dio requests

Use `DioException.isTransportInterruption` to recognize a connection failure
or a timeout during a transfer. For example, a reading app can offer to reload
an article if the connection drops halfway through the download.

## Utilities

See the [utility guides][utility-guides] for usage examples, platform behavior,
and configuration.

### Device

`Device` provides one place to access several device-related features. Use it
when the same part of an application needs several device capabilities.

#### Accelerometer

`DeviceAccelerometer` lets applications respond to device movement on Android
and iOS. It can do things such as supply timed acceleration readings for a
tilt-responsive interface, with a configurable update interval. Use it directly
or through `Device().accelerometer`.

#### Camera

`DeviceCamera` opens the system camera on Android and iOS. It can do things
such as take a profile picture and return the photo for a preview. Use it
directly or through `Device().camera` to check permission or open app settings.

#### Display

`DeviceDisplay` reads information about the physical screen. It can report the
screen's rounded-corner sizes so an interface can align with or avoid them, and
returns null when Flutter or the current mobile platform cannot provide
trustworthy values.

#### Location

`DeviceLocation` requests permission to use the device's location while the app
is open. It can then retrieve current coordinates or a formatted address on
Android and iOS.

#### SIM

`DeviceSim` provides access to the device's SIM capabilities. It can do things
such as get the user SIM country using Android's default SIM.
Country lookup returns null when unavailable, including on iOS, web, and desktop.

#### Specifications

`DeviceSpecs` helps apps adapt to the hardware they run on. It can do things
such as tell a photo editor how much memory the system has so it can choose
a suitable preview size. Each reading returns null when unavailable.

#### Locale

`DeviceLocale` lets applications use the device's regional preferences. It can do
things such as suggest an initial phone-input country from the configured region
on Android, iOS, macOS, and Windows. It returns null when unavailable, including
on Linux and web.

### App Tracking Transparency

`AppTrackingTransparency` lets an iPhone or iPad app check and request permission to track activity across companies. It can do things such as show Apple’s permission prompt before enabling advertising measurement.

### TestFlight detection

`isTestFlight` checks whether an iPhone or iPad app was installed through TestFlight.
It can help you do things such as show a feedback button to beta testers.

### Async

Use the [Async utilities][async-guides] when you want to choose what runs
on each call. Keep one instance for operations that belong together.

#### Queue

`AsyncQueue` runs operations one at a time in the order you submit them.
For example, an editor can finish saving a document before deleting it.

#### Join

`AsyncJoin` starts an operation if none is running. Otherwise, callers share
the result of the operation in progress. For example, two screens can
request the same document and receive it from one download.

#### Retry

`AsyncRetry` tries failed work again after a delay you choose. For example,
a screen can retry an interrupted download and stop waiting when you leave.

#### Debouncer

`AsyncDebouncer` waits for a pause before running the last operation you
submitted. For example, a settings screen can save a slider value once
dragging stops.

### Task

Use the [Task utilities][task-guides] to give a function a rule for how it
runs. Supply the function once, then call the task with its arguments.

#### Retryable task

`RetryableTask` repeats a failed call with the same arguments. For example,
a profile lookup can try the same user ID again after a timeout.

#### Debounced task

`DebouncedTask` calls a function with the latest input after a pause.
For example, a search field can request suggestions when you stop typing.

#### Invalidatable task

`InvalidatableTask` repeats an unfinished request if you mark its result
as outdated. For example, deleting a contact during a lookup can trigger
a fresh lookup before the list appears.

#### Invalidation token

`InvalidationToken` lets you mark several unfinished requests as outdated
together. For example, deleting an item can refresh both a list and its
total count.

### ImagePrefetcher

Prepare images before they appear. For example, a gallery can keep the next
photo ready to display and download later photos one at a time as you swipe.

### Country

`Country` gives applications a consistent way to identify countries and
territories using two- or three-letter identifiers such as `BR` and `BRA` for
Brazil, including established extensions for additional territories. It can
do things such as finding a country from a saved code and supplying its
primary calling code for a phone input.

### Email

`Email` lets an app work with an address. It can do things
such as open a draft to a support address with the user's question filled in,
ready for them to review and send.

### Instagram

`Instagram` lets an app connect people with Instagram accounts by username.
It can do things such as open a photographer's profile from a portfolio.

### Phone number

`PhoneNumber` helps apps work with international numbers. It can do things
such as open a text message with the recipient and a pickup reminder filled
in, ready for the user to edit and send. It also supports phone calls,
validation and display formatting. Use
`PhoneNumberTextInputFormatter` to keep editable text in the selected country's
national format while returning its country and international value.

### Handle input

`HandleTextInputFormatter` keeps account-handle entry free of `@` prefixes and
whitespace. It can do things such as turn a pasted `@Some.Name` into
`Some.Name` while preserving case and Unicode.

### Telegram

`Telegram` lets an app connect people with Telegram accounts by username.
It can do things such as open a chat with a question about an event ready
for the user to review.

### WhatsApp

Use `Whatsapp` to interact with WhatsApp recipients throughout an application.
It can do things such as opening a chat.

## Scope

`oh_my_flutter` supplies reusable building blocks rather than a complete
application framework. The application remains responsible for its state,
navigation, translated text, visual design, and business rules.

[api]: https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/
[async-guides]: https://github.com/Ventairy/oh_my_flutter/tree/main/doc/utilities/async
[ci]: https://github.com/Ventairy/oh_my_flutter/actions/workflows/ci.yml
[ci-badge]: https://github.com/Ventairy/oh_my_flutter/actions/workflows/ci.yml/badge.svg
[example]: https://github.com/Ventairy/oh_my_flutter/blob/main/example/lib/main.dart
[extension-guides]: https://github.com/Ventairy/oh_my_flutter/tree/main/doc/extensions
[guides]: https://github.com/Ventairy/oh_my_flutter/tree/main/doc
[license]: https://github.com/Ventairy/oh_my_flutter/blob/main/LICENSE
[license-badge]: https://img.shields.io/badge/license-MIT-blue.svg
[networking-guides]: https://github.com/Ventairy/oh_my_flutter/tree/main/doc/networking
[pub]: https://pub.dev/packages/oh_my_flutter
[pub-badge]: https://img.shields.io/pub/v/oh_my_flutter.svg
[task-guides]: https://github.com/Ventairy/oh_my_flutter/tree/main/doc/utilities/task
[utility-guides]: https://github.com/Ventairy/oh_my_flutter/tree/main/doc/utilities
[widget-guides]: https://github.com/Ventairy/oh_my_flutter/tree/main/doc/widgets
