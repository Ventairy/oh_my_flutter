# Swap

Use `Swap` when one widget takes the place of another. A label can change
from one value to the next, or an action icon can give way to a progress
indicator.

## Animate a changing label

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

class CountLabel extends StatelessWidget {
  const CountLabel({required this.count, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Swap(
      effect: const ScaleBlurSwapEffect(
        duration: Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        scale: 0.8,
        blur: 6,
      ),
      child: Text('$count', key: ValueKey(count)),
    );
  }
}
```

The first label appears immediately. When the count changes, both labels
shrink together as the new label comes into focus, then return to full size.
The defaults are 300 ms, linear timing, a minimum scale of 0.9 and a blur
sigma of 4 logical pixels.

Put the key on the direct child. A different widget type also triggers a
swap. Updating properties with the same type and key updates the content
in place. Changing the effect alone configures the next exchange.

## Fade between children

Use `effect: const CrossfadeSwapEffect()` to fade one child out as the
other fades in. Both stay sharp and keep their size. By default, the
fade runs linearly over 300 milliseconds. Set `duration` and `curve` to
adjust the timing of an automatic swap.

## Change focus without shrinking

Use `const BlurSwapEffect(blur: 14)` to crossfade the children while the
outgoing content softens and the incoming content sharpens. The default
blur sigma is 4 logical pixels. Set it to zero for a plain crossfade.

## Handle rapid changes

When B replaces A and another value arrives before B finishes entering,
B starts leaving from its current appearance. The next value enters as a
new child, even if it is A again. The original A finishes its own exit.
A local `ValueKey` can return this way. Avoid sharing a `GlobalKey` between
children that may overlap, including their descendants.

The new child immediately determines the layout size and receives input,
focus and accessibility actions. Exiting children stay centered. To keep
neighboring content still, size both children to the same space. Disabling
animations, requesting reduced motion or disabling tickers shows the latest
child immediately.

## Follow a gesture or another animation

To [blend two complete widgets during a Morph](morph.md#blend-two-complete-widgets),
set `flight: const .swap(effect: BlurSwapEffect(blur: 14))` at both ends.

Use `Swap.driven` when you supply the animation yourself. For example, a
custom Morph delegate can swap one part of a larger moving surface.

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

Widget buildFlight(MorphFlight<Widget> flight) {
  return Swap.driven(
    progress: flight.curvedAnimation,
    outgoing: flight.source.properties,
    incoming: flight.destination.properties,
    effect: const BlurSwapEffect(blur: 14),
  );
}
```

At zero the outgoing row is sharp. At one the incoming row is sharp.
Scrub in either direction or hold any intermediate value. Both children
remain mounted, so use distinct global keys. The incoming child determines
size and receives interaction even at zero.

The supplied animation controls timing, easing and reduced motion. The
effect's duration and curve apply only to automatic swaps. Both constructors
accept the same custom effects.

When several rows always change together, put the old rows in one
outgoing child and the new rows in one incoming child. The group then
uses a single exchange. Give a row its own swap when its content changes
independently.

## Design separate entrances and exits

Extend `SwapEffect` to choose exactly what each child does. This example
breaks the outgoing child into particles while the incoming child waits for
part of the exchange before sliding and fading in.

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

class DissolveSwapEffect extends SwapEffect {
  const DissolveSwapEffect({super.duration, super.curve});

  @override
  void applyOutgoing(double progress, EffectTransform transform) {
    transform.disintegrate(progress: progress, direction: const Offset(1, -1));
  }

  @override
  void applyIncoming(double progress, EffectTransform transform) {
    final t = const Interval(0.3, 1).transform(progress.clamp(0.0, 1.0));
    transform
      ..fade(t)
      ..translate(x: 16 * (1 - t), y: 0);
  }
}
```

Both methods receive the same progress. Start the exit with the
child unchanged at zero and finish the entrance with it unchanged at one.
Curves can overshoot, so clamp inputs to operations that require a bounded
range. Operations apply in call order. Keep the number and order of
disintegration calls stable within each method. Delay breakup by passing
zero progress until it should begin.

Keep methods synchronous and free of side effects. Do not retain the
transform. For very brief peaks that could be clipped, override
`incomingBounds` or `outgoingBounds` with an `EffectBounds` covering the
affected side.

See the [Swap API](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/Swap-class.html)
and the [Motion guide](motion.md) for more on shared effect operations.
