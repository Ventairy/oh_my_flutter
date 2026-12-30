# AnimationStatusBuilder

Use `AnimationStatusBuilder` when a widget needs to know whether an animation
is moving forward, reversing or at an endpoint. It works with any animation
value type, including offsets and nullable colors.

## Accept taps after a panel opens

Pass the animation that moves the panel and a child that can stay the same.
This example lets the button receive pointer events once the panel reaches
the end of its entrance animation. Reversing the animation blocks taps again.

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

class PanelAction extends StatelessWidget {
  const new({required this.position, required this.button, super.key});

  final Animation<Offset> position;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: position,
      child: AnimationStatusBuilder(
        animation: position,
        child: button,
        builder: (_, status, child) => IgnorePointer(
          ignoring: !status.isCompleted,
          child: child,
        ),
      ),
    );
  }
}
```

The builder receives the current status on the first build and when the
animation changes status. The optional child is passed through unchanged.
If you omit it, the third argument is null. Keep a stateful child in the same
position in the returned tree to retain its state.

## Choose what should trigger an update

| What your widget needs                       | What to use                   |
| -------------------------------------------- | ----------------------------- |
| Direction or an endpoint                     | `AnimationStatusBuilder`      |
| A changing value such as opacity or position | Flutter’s `AnimatedBuilder`   |
| An action for every status notification      | `Animation.addStatusListener` |

Value changes alone do not trigger a build. Parents and inherited dependencies
can still cause builds. Several changes before the next frame can appear as
one update, so keep side effects out of the builder.

Stopping a controller partway through a transition can leave the status at
`forward` or `reverse`. If you need to react to a manual stop, update the UI
where you stop the controller. A status notification may never arrive.

When you supply another animation, the builder reads its current status and
stops observing the previous one. The owner of each controller must still
dispose it.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/AnimationStatusBuilder-class.html).
