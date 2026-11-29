# SnapList

`SnapList` moves between adjacent items with a swipe, keyboard command, or
controller action. Use it for paged feeds, galleries, or cards that should
settle at a predictable position. It supplies interaction without adding
colors, indicators, or other app styling.

You can build a TikTok-style feed: each item fills the viewport, and swiping
up or down moves to the next or previous item. Use `SnapList.builder` with
`axis: Axis.vertical` (the default), and give the
list the available screen space. Supply your own videos, cards, and controls;
video playback remains the app's responsibility.

Import `package:oh_my_flutter/oh_my_flutter.dart` and provide a bounded width
and height.

## Choose how children are created

```dart
SizedBox(
  height: 240,
  child: SnapList(
    axis: Axis.horizontal,
    spacing: 12,
    children: const [
      Center(child: Text('First card')),
      Center(child: Text('Second card')),
    ],
  ),
)
```

The normal constructor mounts every child and retains its state until the
child is removed. Use it for small collections.

For larger collections, build items lazily:

```dart
SnapList.builder(
  itemKeyBuilder: (index) => ValueKey(entries[index].id),
  itemCount: entries.length,
  itemBuilder: (context, index) => EntryCard(
    entry: entries[index],
  ),
)
```

Lazy children outside the visible and prepared range may be disposed. Use
Flutter's `AutomaticKeepAliveClientMixin` when particular children must retain
state. Appending items preserves existing positions. Use a unique key that follows each item through insertions and reorderings.

## Removing items

Set `removalTransitionBuilder` to animate a visible card when its key disappears.
For example, return `FadeTransition(opacity: progress.drive(Tween<double>(begin: 1, end: 0)), child: child)`.
The successor appears behind the outgoing item. If no successor remains, the
list settles on its trailing content, or the previous item when there is no
trailing content. Offscreen removals and reduced motion update immediately.
`removalDuration` defaults to 300 ms and starts when the transition is ready.

## Size and motion

`axis` defaults to vertical. Every item fills the viewport after padding;
`spacing` adds a gap without reducing the item size. Safe-area spacing remains
the caller's choice. `alignment` is retained, but with full-viewport items its
values produce the same resting position.

Every drag or fling advances at most one item. Nested content scrolls normally
and transfers the same drag to the list when it reaches an edge with an
adjacent target. Mouse dragging follows Flutter's inherited device policy;
wheel, trackpad, keyboard, and accessibility scrolling are supported.

Set `commitThreshold` and motion settings directly on
`SnapList`. Curves default to linear; select easing explicitly, for example:

```dart
SnapList(
  duration: const Duration(milliseconds: 300),
  curve: Curves.easeOutCubic,
  children: cards,
)
```

`curve` and `duration` apply to forward movement.
`reverseCurve` and `reverseDuration` apply to previous-item navigation, backward
swipes, and returning after a cancelled drag. When omitted, they use `curve` and
`duration`, respectively. Set them only when the return should feel different.
Reduced motion changes items without
animated travel.

## Animate arriving and departing items

Use `incomingTransitionBuilder` to fade, scale, or otherwise change an item
as it arrives. Use `outgoingTransitionBuilder` independently for the item being
left. These effects follow the scroll position during dragging and snapping;
they do not start a separate timed animation. For example, fade the incoming
card in while slightly shrinking the outgoing card:

```dart
SnapList(
  incomingTransitionBuilder: (context, animation, details, child) =>
      FadeTransition(opacity: animation, child: child),
  outgoingTransitionBuilder: (context, animation, details, child) =>
      ScaleTransition(
        scale: Tween<double>(begin: 1, end: 0.92).animate(animation),
        child: child,
      ),
  children: cards,
)
```

Incoming progress goes from `0` before arrival to `1` at rest. Outgoing progress
goes from `0` at rest to `1` after departure, so a fade-out can use
`Tween<double>(begin: 1, end: 0).animate(animation)`.
The inactive effect stays at its resting value. If both are provided, the
incoming effect wraps the outgoing effect. Omitting a builder adds no effect.

Both builders receive `details.isReverse == true` when moving toward a previous item,
including in horizontal right-to-left lists. To fade only when moving forward,
keep the same transition widget but supply a constant animation for backward
movement:

```dart
incomingTransitionBuilder: (context, animation, details, child) =>
    FadeTransition(
      opacity: details.isReverse ? const AlwaysStoppedAnimation<double>(1) : animation,
      child: child,
    ),
```

Reversing or cancelling a swipe rewinds its progress without changing its
navigation direction. Reaching the original item and moving toward the other
neighbor starts a transition in the other direction. Interrupted movement
continues from its current progress.

The builders receive an `Animation<double>` owned by the list. Pass it directly
to a transition widget, or use `animation.drive(...)` / `Tween.animate(...)`
to map its values. The animation keeps the same identity while the item's
transition is mounted; do not dispose it. Builders are not called on every
scroll update. If your custom effect reads `animation.value`, read it inside
an `AnimatedBuilder` listening to that animation.

Animation status follows progress: `forward` as progress increases, `reverse`
as it decreases, `dismissed` at zero, and `completed` at one. This differs from
`details.isReverse`, which identifies navigation toward a previous item. Inactive
effects return to their resting values.

Reuse the supplied `child` and keep the returned widget structure consistent
across progress and direction changes to preserve child state. Each effect
must produce normal appearance at its resting value. Use visual effects rather
than changing item layout if the child should keep its normal scroll geometry.

Trailing content uses the same builders when it arrives or departs. Its
measured reveal distance determines transition progress. While it is shown,
the last item keeps its completed outgoing effect; returning brings that item
back with its incoming effect. Appending items applies the incoming effect to
the first new item. Reduced motion supplies resting values without intermediate
effects.

Both callbacks receive `SnapListTransitionDetails` as their third argument:

- `isReverse`: navigation toward a previous item; cancellation retains that direction.
- `isTrailing`: the supplied child is the trailer, never a real item.
- `involvesTrailing`: the effect belongs to a trailing reveal, including the
  last item's departure. It stays true for that departure if more items arrive
  before it finishes.

For example, keep the last card visible while moving it aside for the trailer:

```dart
outgoingTransitionBuilder: (context, animation, details, child) => FadeTransition(
  opacity: details.involvesTrailing && !details.isTrailing
      ? const AlwaysStoppedAnimation<double>(1)
      : Tween<double>(begin: 1, end: 0).animate(animation),
  child: child,
),
incomingTransitionBuilder: (context, animation, details, child) => FadeTransition(
  opacity: details.involvesTrailing && !details.isTrailing
      ? const AlwaysStoppedAnimation<double>(1)
      : animation,
  child: child,
),
```

Use `details.isTrailing` instead to skip only the trailer's effect, or
`details.involvesTrailing` to skip the effect on both children. Keeping the
transition widget and changing only its animation preserves child state.

## Observe and navigate

Attach a `SnapListController` to one list, then use `next()` or `previous()`.
Their futures complete true when the adjacent real item settles, or false
when unavailable, interrupted, or settled on trailing content. Appending items
while trailing content is shown can advance the list afterward. Dispose the controller when finished.

Use `jumpTo(index)` to show any real item immediately, without scrolling through
the items between it and the current one. Call it after the list has laid out,
with an index from `0` through the last item. A jump interrupts an active drag or
navigation. Trailing content has no index to jump to.

The controller is listenable. `index` changes when an item settles or is jumped
to, and stays at the last real item while trailing content is shown. `position` is continuous,
with integer values at item anchors. Empty lists have no index or position.
`isMoving` excludes stationary trailing content.

Use `onIndexChanged: (index, source) { ... }` to react to a new main item.
For example, you can record a swipe in analytics when `source` is
`SnapListIndexChangeSource.swipe` and skip it for a controller-driven change.

`pointerScroll` covers wheel-style input and recognized trackpad pans.
`keyboard` covers SnapList's arrow and page keys, and `programmatic` covers
controller commands. `contentUpdate` covers changes caused by list updates,
such as a selected item moving to a new index. If Flutter does not provide a
reliable origin, SnapList reports `unknown`. This can happen with accessibility
scrolling.

Initial mounting and movement that keeps the same main-item index do not emit a
callback. A new gesture or controller action interrupts movement from its
current position.

## Trailing content

Use `trailingBuilder` for content revealed after the last item: a loading
indicator, retry button, end message, or another widget of your choice.
Trailing content has no item index.

```dart
SnapList.builder(
  itemKeyBuilder: (index) => ValueKey(entries[index].id),
  itemCount: entries.length,
  itemBuilder: (context, index) => EntryCard(entry: entries[index]),
  onIndexChanged: (index, _) {
    if (index >= entries.length - 2 && !isLoading && hasMore) {
      fetchMore();
    }
  },
  trailingBuilder: (context) => SizedBox(
    height: 96,
    child: Center(
      child: loadError != null
          ? TextButton(onPressed: fetchMore, child: const Text('Try again'))
          : Text(hasMore ? 'Loading…' : 'All caught up'),
    ),
  ),
)
```

The app decides when to fetch, prevents duplicate requests, handles errors,
and appends items. SnapList does not know whether trailing content represents
loading, an error, or a permanent footer.

### Choose the reveal size

The trailing child's measured size along `axis` determines how far the last
item moves. It receives loose constraints along that axis, up to the padded
viewport size, and fills the cross axis. A small child produces a small reveal.
Use `SizedBox.expand(child: ...)` to fill the viewport and fully move past the
last item. For a naturally sized column, use `mainAxisSize: MainAxisSize.min`.
A `LayoutBuilder` inside the trailing builder can read the available size.

A bare `Expanded` is not valid here; it requires a `Row` or `Column` parent.
Omit `trailingBuilder` or return `SizedBox.shrink()` for no reveal. With no
items, trailing content starts at the viewport's leading edge.

### Append while trailing content is visible

Once the user commits a swipe to trailing content, appending items advances
to the **first newly appended item**, including during the reveal animation.
Only one item is advanced, regardless of how many arrive. Returning to an item
or cancelling a drag cancels that automatic advance. Appending elsewhere
preserves the selected item.

Changes to trailing content alone do not advance the list. If its measured
size changes while shown, the reveal adjusts to fit; removing it returns to
the last item. These transitions respect reduced motion.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/SnapList-class.html)
for all constructor and member contracts.

## Optional pages between items

Use `transientItem` to offer a swipeable page after a group of main items. The
builder receives the preceding main item's zero-based index. Read prepared
content here and rebuild the list when availability changes.

```dart
transientItem: .every(5, builder: (context, index) => readyCards[index]),
```

Returning null skips the opportunity. Both the preceding item and the extra
page share the same controller index and position, even while swiping between
them. Next and previous visit the page; jumping to its main index selects the
main item. A change elsewhere keeps the visible item in place. If a visible
extra disappears, scrolling resumes at the next item, the trailer, or the last
item when there is no trailer.
