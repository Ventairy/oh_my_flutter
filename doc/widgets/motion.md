# Motion

Wrap a widget with `Motion` to apply a reusable visual effect without changing
the child's layout.

## Choose how movement ends

Use `Motion` when a child should reach a known pose over a fixed duration.
Use `Motion.continuous` when a child should keep moving until something
changes. Both respect the platform's reduced-motion preferences.

```dart
Motion.continuous(
  activation: .when(isLoading),
  effect: const .rotate(),
  child: const Icon(Icons.refresh),
)
```

Omit `activation` for automatic movement. Use `.when(condition)` to follow
a boolean, or `.controlled(movement)` to issue commands. The child stays
interactive. Use `IgnorePointer` if you want to block touch input.

## Start, stop and reinforce movement

Keep a `ContinuousMotionController` in your State and dispose it with the
State. Call `start()` to keep moving and `stop()` to settle. Call
`stop(immediately: true)` to skip the release. Calling `attack()` gives
brief feedback. Repeated attacks strengthen the current movement without
restarting its rhythm.

```dart
final movement = ContinuousMotionController();

@override
void dispose() {
  movement.dispose();
  super.dispose();
}

@override
Widget build(BuildContext context) => Motion.continuous(
  activation: .controlled(movement),
  effect: const .shake(offset: Offset(4, 0)),
  child: IconButton(
    icon: const Icon(Icons.notifications),
    onPressed: movement.attack,
  ),
);
```

A shared controller remembers `start()` and `stop()` for future children.
An attack replaces a sustained start. It affects only children already
attached. At full strength an attack begins releasing immediately.

| Effect                | Movement at full strength                     | Attack | Release |
| --------------------- | --------------------------------------------- | ------ | ------- |
| `.shake(offset: ...)` | 6 cycles per second along the given offset    | 50 ms  | 250 ms  |
| `.rotate()`           | 360 degrees per second clockwise              | 200 ms | 300 ms  |
| `.floating()`         | 8 logical pixels each way over 2400 ms        | 0 ms   | 300 ms  |
| `.pulseFade()`        | Fades to half opacity and back over 2 seconds | 0 ms   | 200 ms  |

Override `attack` and `release` with nonnegative durations. At half strength
a rise needs half the attack time. A zero duration skips that stage. With
both stages at zero, `attack()` produces no visible motion.

A shake keeps its frequency during release. Rotation slows and holds its
final angle until the next start. Set `degreesPerSecond` below zero to spin
counterclockwise. Floating and pulsing accept a positive `period` for one
cycle, a `curve` for its pacing and a `delay` before starting from rest.

A disabled `TickerMode` pauses continuous movement. Reduced motion ends
temporary feedback. When motion is enabled again, sustained activation
can resume.

## Create continuous movement

Extend `ContinuousMotionEffectDelegate` to define how a widget moves as
its activation changes. Give the delegate to `Motion.continuous` with
`effect: .custom(Breathe())`. Supply bounds that cover every pose.
`elapsed` tracks movement time. `weight` rises from zero to one and falls
back to zero. `weightedElapsed` accumulates time in proportion to weight,
so a second at half weight adds half a second. Use it to slow a movement
to a stop. Keep `apply` synchronous and free of side effects.

```dart
class Breathe extends ContinuousMotionEffectDelegate {
  const Breathe() : super(
    attack: const Duration(milliseconds: 300),
    release: const Duration(milliseconds: 500),
  );

  @override
  EffectBounds get bounds => const EffectBounds(maximumScale: 1.1);

  @override
  void apply(ContinuousMotionProgress progress, EffectTransform transform) {
    final phase = (progress.elapsed.inMilliseconds % 2000) / 2000;
    final swell = 4 * phase * (1 - phase);
    transform.scale(1 + 0.1 * swell * progress.weight);
  }
}
```

## Apply a timed effect

Timed effects start immediately, last 300 milliseconds, use `Curves.linear`
and play once unless configured otherwise.

```dart
const Motion(
  effect: .fadeIn(),
  child: Text('Ready'),
)

const Motion(
  effect: .scaleIn(scale: 0.6),
  child: Icon(Icons.check),
)

const Motion(
  effect: .scaleOut(scale: 0.6),
  child: Icon(Icons.close),
)

const Motion(
  effect: .move(
    begin: Offset(-24, 0),
    end: Offset.zero,
  ),
  child: Icon(Icons.arrow_forward),
)

const Motion(
  effect: .rotate(degrees: 90),
  child: Icon(Icons.refresh),
)

const Motion(
  effect: .shake(
    offset: Offset(6, 0),
    count: 3,
    damping: 1,
    duration: Duration(milliseconds: 1300),
    curve: Curves.easeOutBack,
  ),
  child: Icon(Icons.warning_amber),
)
```

The `scale` argument of `.scaleIn()` is the starting size before the child reaches its
normal size. The `scale` argument of `.scaleOut()` is the ending size after the child
leaves its normal size. Both effects preserve the child's layout dimensions.

The `degrees` argument of `.rotate()` is the angle relative to the child's starting
orientation. Positive values turn clockwise on screen; negative values turn
counterclockwise. The child rotates around its center without changing layout.
Set `degrees: 360` for a full turn.

The `offset` argument of `.shake()` sets both direction and strength. Use a horizontal,
vertical, or diagonal offset, and reverse its coordinates to reverse the first
excursion. `count` controls how many alternating excursions occur. Set
`damping` to zero to retain the requested strength or one to taper it linearly
toward rest.

## Combine timed effects

Use `Motion.list` to run effects concurrently or stagger them with independent
delays:

```dart
const Motion.list(
  effects: [
    .fadeIn(),
    .scaleIn(
      scale: 0.6,
      delay: Duration(milliseconds: 80),
    ),
  ],
  child: Text('Ready'),
)
```

The first effect is applied first, and each following effect composes around
the result. Keep the effects list immutable after passing it to `Motion.list`.
Each effect keeps its own delay, timing, playback, and lifecycle callbacks.

## Choose timed startup behavior

Motion plays automatically when it first mounts. Set `startup` to display a
static effect state instead:

```dart
Motion(
  startup: MotionStartup.skip,
  controller: motionController,
  effect: const .fadeIn(),
  child: const Text('Saved'),
)
```

`MotionStartup.play` keeps automatic playback. `MotionStartup.hold` displays
every effect at progress `0`, while `MotionStartup.skip` displays every effect
at progress `1`. Held and skipped effects do not wait, play, or call lifecycle
callbacks, and they remain interactive with the default `interactive` value.

Startup behavior applies only when the widget mounts. Rebuilding with another
`startup` value does not change the visible state; give the widget a new key to
apply different startup behavior. A later `MotionController.play()` call
starts held or skipped motion normally from progress `0`, including each
effect's configured delay.

For `Motion.list`, startup applies the same progress endpoint to every effect.
A looping effect should already render equivalent states at progress `0` and
`1`, so holding or skipping it produces the same resting appearance.

## Replay timed motion

Pass a `MotionController` to control one or more motion widgets from calling
code. The controller can be kept alongside other application state and shared
with `Motion` and `TextMotion` widgets when several motions should respond to
the same command.

The controller currently provides `play()` for starting a new motion run:

```dart
final motionController = MotionController();

Motion(
  controller: motionController,
  startup: MotionStartup.skip,
  effect: const .fadeIn(),
  child: const Text('Saved'),
)

FilledButton(
  onPressed: motionController.play,
  child: const Text('Play again'),
)
```

Calling `play()` returns every attached motion to its initial visual state and
starts a new run, regardless of its startup behavior. Each effect waits for its
configured delay again. A call during playback interrupts the current run,
while a call after completion replays a one-shot effect.

Calling `play()` while no motion widgets are attached does nothing.

## Timed lifecycle and interaction

`onStart` runs after an effect's delay. `onEnd` runs when a one-shot effect
completes. Looping effects do not call `onEnd` while mounted, and canceled or
disposed effects are not reported as completed.

```dart
Motion(
  effect: .fadeIn(
    onStart: handleMotionStarted,
    onEnd: handleMotionCompleted,
  ),
  child: const Text('Ready'),
)
```

Pointer interaction is ignored by default while any effect is waiting or
playing. Set `interactive: true` to accept input during playback. A looping
effect otherwise keeps interaction disabled while playing. Held and skipped
startup states are idle and do not block interaction.

Reduced-motion one-shot effects call `onStart` followed immediately by
`onEnd` while showing their finished visual state. Looping effects remain at
their initial visual state and do not start lifecycle callbacks while reduced
motion is enabled.

A disabled `TickerMode` mutes visual updates. A pending `onStart` waits until
the subtree is enabled; playback can then catch up to its elapsed position.
Looping effects do not complete while mounted and therefore never call
`onEnd`.

Set `playback: MotionPlayback.loop` on an effect that should repeat. Make its
progress `0` and `1` visuals equivalent so cycles remain seamless. Be careful
with a looping effect whose initial visual hides or displaces essential
content, because reduced motion intentionally keeps that initial visual.

## Create a custom timed effect

Extend `MotionEffectDelegate` to define how a widget changes over a fixed
duration. Use `effect: .custom(SlideInMotionEffect())` with either `Motion`
or `TextMotion` to apply the same animation to a widget or each character.

```dart
class SlideInMotionEffect extends MotionEffectDelegate {
  const SlideInMotionEffect()
    : super(duration: const Duration(milliseconds: 240));

  @override
  void apply(double progress, EffectTransform transform) {
    transform.translate(x: 24 * (1 - progress), y: 0);
  }
}
```

One-shot effects use the enclosing Motion's startup behavior; use a
`MotionController` to play one on demand or replay one. Looping effects should
render equivalent states at progress 0 and 1 so their cycles remain seamless.

`apply` is called during both effect setup and visible playback. Keep it
deterministic, synchronous, and free of side effects. `EffectTransform`
supports opacity, translation, uniform scale, rotation in degrees, and blur.

### Bring content into focus

Use `transform.blur(sigma)` to soften the content as it enters or leaves.
Sigma is measured in logical pixels. Start with a small value such as `3`
and end at `0` to bring the content into focus. A fade can make the same
reveal feel gentler. In `TextMotion`, set `stagger` to bring neighboring
characters into focus in sequence.

For design references, see [Emil Kowalski’s Linear intro](https://x.com/emilkowalski/status/1987892934587412676)
and [Rauno Freiberg’s motion choreography](https://x.com/raunofreiberg/status/1965344575507365926).

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

class FocusReveal extends MotionEffectDelegate {
  const FocusReveal() : super(duration: const Duration(milliseconds: 240));

  @override
  void apply(double progress, EffectTransform transform) {
    final t = progress.clamp(0.0, 1.0);
    transform
      ..fade(t)
      ..blur(3 * (1 - t));
  }
}
```

Each call acts on the visual state produced by the calls before it. For
example, a scale after blur also scales the softened edges. With a delayed
effect, start at sigma `0` to keep the content sharp until that effect plays.

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

class SoftDisintegration extends MotionEffectDelegate {
  const SoftDisintegration() : super(duration: const Duration(milliseconds: 360));

  @override
  void apply(double progress, EffectTransform transform) {
    final t = progress.clamp(0.0, 1.0);
    transform
      ..disintegrate(progress: t, direction: const Offset(1, -0.5))
      ..blur(12 * t * (1 - t));
  }
}
```

### Declare bounds for brief or abrupt transformations

A timed delegate can leave `bounds` unset for a gradual, one-way change
such as the slide above. If the effect oscillates, changes abruptly or
overshoots its endpoints, declare its furthest reach to avoid clipping.
Include any overshoot introduced by the curve. For a brief blur, set
`maximumBlurSigma` to the largest blur value. If the exact range is hard
to calculate, allow a little extra room.

```dart
import 'dart:math' as math;

class JitterMotionEffect extends MotionEffectDelegate {
  const JitterMotionEffect({required this.offset});

  final Offset offset;

  @override
  EffectBounds get bounds {
    final extent = Offset(offset.dx.abs(), offset.dy.abs());
    return EffectBounds(
      minimumOffset: -extent,
      maximumOffset: extent,
    );
  }

  @override
  void apply(double progress, EffectTransform transform) {
    final displacement = math.sin(progress * math.pi * 12);
    transform.translate(
      x: offset.dx * displacement,
      y: offset.dy * displacement,
    );
  }
}
```

For a brief scale pulse that may grow to `1.4`, declare a scale-only bound.

```dart
@override
EffectBounds get bounds =>
    const EffectBounds(maximumScale: 1.4);
```

The offset fields default to zero and `maximumScale` defaults to one.
`maximumScale` is the largest absolute uniform scale the effect can reach;
values below one require no additional paint area. Motion may keep more area
available when it finds a larger translation, scale, or configured curve
overshoot than the declared range.

For a brief rotation, declare the largest absolute angle it can reach.

```dart
@override
EffectBounds get bounds =>
    const EffectBounds(maximumRotationDegrees: 90);
```

`maximumRotationDegrees` reserves room for the child to turn around its center.

## Disintegrate content

`MotionEffect.disintegrate` breaks a widget into rounded particles that shrink and
fade away. Direction controls travel rather than speed. Nonzero vectors are
normalized; `Offset.zero` keeps every piece in place, including its random
movement. The target particle size is 2.2 logical source pixels. Large
widgets may use larger pieces to keep the effect affordable.

```dart
Motion(
  effect: const .disintegrate(
    direction: Offset(0, -1),
    duration: Duration(seconds: 2),
  ),
  child: const Text('See you around'),
)
```

The child is captured once when playback is requested. Its appearance stays
frozen for that run. Preparation finishes before playback and `onStart` begin;
the configured duration does not include preparation. Calling `play()` again
captures the current child and replaces the previous run. With looping playback,
the same captured content is reused until replay.

### Compose a custom effect

Use `disintegrate` inside the same `apply` method as the other operations:

```dart
class ShrinkingDisintegrateMotionEffect extends MotionEffectDelegate {
  const ShrinkingDisintegrateMotionEffect({
    super.duration = const Duration(seconds: 2),
    super.onEnd,
  });

  @override
  void apply(double progress, EffectTransform transform) {
    transform.disintegrate(
      progress: progress,
      direction: const Offset(0, -1),
    );
    transform.scale(1 - 0.2 * progress);
  }
}
```

Operations apply in declaration order. Scaling after disintegration scales the
pieces and their displacement together. Scaling before it changes the input
before the pieces move. If blur comes before disintegration, the pieces keep the
blur they had when breakup began. Blur applied after disintegration can keep
changing as the pieces move. Multiple disintegration calls compose in order too.

Keep the number and order of `disintegrate` calls constant throughout playback.
To delay breakup, pass an interval-transformed progress instead of conditionally
calling the method. Progress outside zero through one is clamped. Particle patterns are repeatable without a seed setting.

### Keep changing content underneath

The default `renderPresentation: MotionRenderPresentation.replace` displays
captured motion instead of the live child. Use `.overlay` when the child should
change underneath, such as removing an item from a feed while its old pixels
continue disappearing above the next item. Make that update in `onStart`, when
the captured output is ready, and set `interactive: true` to keep the live child
interactive during the animation. The overlay does not accept pointer input.

Captured effects need paintable Flutter content. Native platform views are not
guaranteed to appear in captures. If preparation is unavailable, motion skips the
visual treatment while preserving lifecycle callbacks. The same primitive works
in `TextMotion`, with its existing typography and per-character timing rules.

## Driving an effect from a transition

Use `Motion.driven` for a gesture or transition that already provides progress.
Its animation supplies the timing, easing and direction. Values can move from
zero to one and back. Automatic playback options and callbacks on the effect
apply to self-playing motion.

```dart
removalTransitionBuilder: (context, progress, child) => Motion.driven(
  progress: progress,
  effect: const .disintegrate(direction: Offset(-1, -1)),
  child: child,
),
```

SnapList keeps the outgoing child visible while the effect prepares. With an
independent animation, a prepared effect displays the current progress.
