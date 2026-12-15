# ImagePrefetcher

Prepare images before someone scrolls or swipes to them. For example, a gallery
can keep nearby thumbnails ready while downloading larger photos farther ahead.

## Keep nearby images ready

Create one prefetcher for each group of images you want to schedule together.
Call `update` whenever the selection changes. Pass the complete selection each
time, including images you still want to keep ready.

```dart
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

final thumbnails = ImagePrefetcher();

void prepareThumbnails(List<ImageProvider<Object>> nearby) {
  thumbnails.update(
    requests: .concurrent([
      for (final image in nearby) .precache(image, keepAlive: true),
    ], maxConcurrency: 2),
  );
}
```

Use the same providers and resize dimensions for preparation and display.
For images that depend on the local environment, pass
`configuration: createLocalImageConfiguration(context)` to `update`. Changing
the configuration starts a fresh selection.

- `.precache(image)` decodes the image for faster display. It can leave the cache
  before you use it.
- `.precache(image, keepAlive: true)` keeps the decoded image ready while you
  request retention. Use this sparingly because large images can exhaust memory.
- `.download(image: image, download: ...)` lets you save a file for later
  without decoding it. Supply a callback that fills the same cache the display
  provider reads. Complete its future when the file is available or throw on failure.

Equal providers share the first position in the list. Retention takes precedence
over ordinary precaching, which takes precedence over downloading. A download
already underway finishes before the same provider is prepared for display.

## Prioritize one image

Pass a priority image to hold back new ordinary requests until it succeeds or
fails. For example, prepare the selected photo first, decode its neighbor next
and save a more distant photo for later.

```dart
final photos = ImagePrefetcher();

void preparePhotos({
  required ImageProvider<Object> selected,
  required ImageProvider<Object> next,
  required ImageProvider<Object> later,
  required Future<void> Function() saveLater,
}) {
  photos.update(
    priority: .precache(selected),
    requests: .sequential([
      .precache(next),
      .download(image: later, download: saveLater),
    ]),
  );
}
```

Use `.sequential` to prepare ordinary requests one at a time, or
`.concurrent` with a positive `maxConcurrency` to allow several at once.
Both start requests in list order.

Changing the selection drops unwanted queued requests. Work that already
started can finish. A new priority may use one extra slot while earlier work
finishes. If all slots are occupied, the newest priority goes next. Lowering
the limit lets earlier work finish before more starts.

## Respond to successful loads and failures

Pass `onLoaded` to receive the provider when it first succeeds during the
current selection. `hasLoaded(image)` reports whether a download or decode
succeeded during that selection. A successful download alone does not mean
the image is decoded.

A failed request lets other work continue. Repeating the same selection
does not retry it. Call `retry(image)` after connectivity returns or when a
visible image recovers and you want to keep it ready again. This only retries
failed images that are still requested. Removing and later reintroducing a
failed image also permits a fresh attempt.

## Clear the selection

Use `prefetcher.update(requests: const .sequential([]))` to release retained
images and clear pending work. Released images may remain cached for reuse.
Call `prefetcher.dispose()` when finished, for example in your widget's
`dispose` method. You will receive no further load notifications.

See the [ImagePrefetcher API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/ImagePrefetcher-class.html) for the full contract.
