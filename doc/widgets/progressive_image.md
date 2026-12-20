# ProgressiveImage

Show the best available version of an image while the preferred version loads.
Each improvement appears immediately, with no fade between versions.

## Rank versions of one image

Pass a nonempty list of Flutter image providers in order of preference.
Only the first provider can start a load. A single provider also works.

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

Widget profilePhoto({
  required ImageProvider<Object> original,
  required ImageProvider<Object> thumbnail,
}) {
  return ProgressiveImage(
    ranking: [original, thumbnail],
    width: 240,
    height: 240,
    fit: .cover,
  );
}
```

For example, use the same thumbnail provider as the previous screen. If Flutter
has the thumbnail in memory, it appears immediately. If it is already loading,
it can appear as soon as it is ready. A preview stored only on disk is skipped.
With no available frame, the background remains visible.

List order determines which version wins, regardless of dimensions or timing.
A late thumbnail cannot replace a higher-ranked image. Use fixed bounds to
keep the layout stable when the image changes.

## Size images for the display

Choose a source with enough pixels for the largest size the user will see.
For example, a 96 logical pixel thumbnail on a 2× display needs about 192
pixels across. Request a thumbnail from the server when available. For a
large local original, use [ResizeImage](https://api.flutter.dev/flutter/painting/ResizeImage-class.html)
to limit decoded memory. Layout width and height alone do not limit it.

Reuse the same resized provider as the preview on the next screen. A different
decode width produces a different cache key. During a zoom transition, keep
the target size fixed so the image can sharpen without a new request at each
intermediate size.

## Change the photo

Supply a new list when the image changes. Include the old provider only if it
remains a valid preview. Give different photos different cache keys, for
example by versioning a URL when its contents change.

## Handle completion and retry

Use `onLoaded` to react once to the first frame of the preferred image.
Preview failures are skipped. When the preferred image fails, the best
available preview stays visible. Without an error handler, Flutter reports
the failure.

```dart
ProgressiveImage(
  ranking: [original, thumbnail],
  onError: (error, stackTrace, retry) {
    // Let the user decide when to retry.
    showRetryButton(onPressed: retry);
  },
)
```

Each failure supplies a fresh retry callback. Calling it again, calling it
after disposal, or calling it after switching to another preferred image has
no effect.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/ProgressiveImage-class.html)
for display options and callback signatures.
