# VisibilityListener

`VisibilityListener` detects when a widget comes into view or goes out of view.
For example, a photo gallery can play a preview only while the visitor
can see part of it.

## Detect when the child appears

Wrap the widget you want to observe. Supply either callback or both.

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

Widget preview({
  required Widget child,
  required VoidCallback play,
  required VoidCallback pause,
}) {
  return VisibilityListener(
    onAppear: play,
    onDisappear: pause,
    child: child,
  );
}
```

`onAppear` runs after the first frame that shows any part of the child.
It runs again each time the child returns to view. Scrolling from partial
to full visibility or replacing the callback does not trigger it again.

## Detect when the child disappears

`onDisappear` runs when a previously visible child goes completely out of
view while still mounted. A child that starts offscreen stays silent until
it appears. A list can remove a child entirely, so release resources in
the owner's `dispose` method too.

## What counts as visible?

The listener uses the child's rectangular bounds and surrounding clips.
Curved clips and rotations can give approximate results. A widget covering
the child, such as a floating panel, can leave it marked visible.

Track route changes and app backgrounding separately if they affect what
your app considers visible.

[API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/VisibilityListener-class.html)
