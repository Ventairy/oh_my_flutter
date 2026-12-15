import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '_test_image.dart';

void main() {
  late ImagePrefetcher prefetcher;
  late TestImage current;
  late TestImage next;
  late TestImage distant;
  late List<String> starts;
  late List<ImageProvider<Object>> loaded;

  late ImageInfo pixel;
  setUpAll(() async {
    pixel = ImageInfo(image: await createTestImage());
  });
  tearDownAll(() => pixel.dispose());

  setUp(() {
    starts = [];
    loaded = [];
    prefetcher = ImagePrefetcher(onLoaded: loaded.add);
    current = TestImage(onStart: () => starts.add('current'));
    next = TestImage(onStart: () => starts.add('next'));
    distant = TestImage(onStart: () => starts.add('distant'));
  });

  tearDown(() => prefetcher.dispose());

  testWidgets('when thumbnails repeat, it should retain both unique images concurrently', (tester) async {
    prefetcher.update(
      requests: .concurrent([
        .precache(current, keepAlive: true),
        .precache(current),
        .precache(next, keepAlive: true),
      ], maxConcurrency: 2),
    );
    current.frame.complete(pixel.clone());
    next.frame.complete(pixel.clone());
    await tester.pump();
    imageCache.clear();
    expect(
      (starts.join(), imageCache.statusForKey(current).live, imageCache.statusForKey(next).live),
      ('currentnext', true, true),
    );
  });

  testWidgets('when reopening after memory pressure, it should paint the retained image on the first frame', (
    tester,
  ) async {
    prefetcher.update(requests: .sequential([.precache(current, keepAlive: true)]));
    current.frame.complete(pixel.clone());
    await tester.pump();
    tester.binding.handleMemoryPressure();
    await tester.pumpWidget(Image(image: current));
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
  });

  testWidgets('when a priority image is ready, it should decode the next before downloading farther files', (
    tester,
  ) async {
    prefetcher.update(priority: .precache(current), requests: .sequential([.precache(next), distant.download]));
    final initial = starts.join();
    current.frame.complete(pixel.clone());
    await tester.pump();
    final afterPriority = starts.join();
    next.frame.complete(pixel.clone());
    await tester.pump();
    expect(
      (initial, afterPriority, starts.join(), distant.decodes),
      ('current', 'currentnext', 'currentnextdistant', 0),
    );
  });

  testWidgets('when swiping back, it should restore the original priority without starting it twice', (tester) async {
    prefetcher
      ..update(priority: current.download, requests: .sequential([distant.download]))
      ..update(priority: next.download, requests: .sequential([distant.download]))
      ..update(priority: current.download, requests: .sequential([distant.download]));
    next.file.complete();
    await tester.pump();
    final before = starts.join();
    current.file.complete();
    await tester.pump();
    expect((before, starts.join()), ('currentnext', 'currentnextdistant'));
  });

  testWidgets('when priorities change rapidly, it should reserve only one extra slot and skip stale requests', (
    tester,
  ) async {
    final obsolete = TestImage();
    prefetcher
      ..update(requests: .sequential([current.download]))
      ..update(priority: next.download, requests: const .sequential([]))
      ..update(priority: obsolete.download, requests: const .sequential([]))
      ..update(priority: distant.download, requests: const .sequential([]));
    final before = starts.join();
    next.file.complete();
    await tester.pump();
    expect((before, starts.join(), obsolete.downloads), ('currentnext', 'currentnextdistant', 0));
  });

  testWidgets('when refreshing during an old decode, it should start the next image after the new priority settles', (
    tester,
  ) async {
    prefetcher
      ..update(requests: .sequential([.precache(current)]))
      ..update(priority: next.download, requests: .sequential([.precache(distant)]));
    next.file.complete();
    await tester.pump();
    expect(starts, ['current', 'next', 'distant']);
  });

  testWidgets('when all slots are busy, it should allow visible images to load independently', (tester) async {
    prefetcher.update(requests: .sequential([current.download, .precache(next)]));
    next.frame.complete(pixel.clone());
    await tester.pumpWidget(Image(image: next));
    await tester.pump();
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
  });

  testWidgets('when upgrading a pending file, it should wait for the download and notify only once', (tester) async {
    prefetcher
      ..update(requests: .sequential([current.download]))
      ..update(requests: .sequential([.precache(current)]));
    final before = current.decodes;
    current.file.complete();
    await tester.pump();
    current.frame.complete(pixel.clone());
    await tester.pump();
    expect((before, current.downloads, current.decodes, loaded.length), (0, 1, 1, 1));
  });

  testWidgets('when an upgrade is withdrawn, it should keep the downloaded file without decoding', (tester) async {
    prefetcher
      ..update(requests: .sequential([current.download]))
      ..update(requests: .sequential([.precache(current)]))
      ..update(requests: .sequential([current.download]));
    current.file.complete();
    await tester.pump();
    expect((current.decodes, prefetcher.hasLoaded(current)), (0, true));
  });

  testWidgets('when a download fails, it should allow a stronger preparation to recover', (tester) async {
    prefetcher.update(requests: .sequential([current.download]));
    current.file.completeError(StateError('offline'));
    await tester.pump();
    prefetcher.update(requests: .sequential([.precache(current)]));
    current.frame.complete(pixel.clone());
    await tester.pump();
    expect(prefetcher.hasLoaded(current), isTrue);
  });

  testWidgets('when different stages share an image, it should retain at the earliest position', (tester) async {
    prefetcher.update(
      priority: current.download,
      requests: .sequential([next.download, .precache(current, keepAlive: true)]),
    );
    current.frame.complete(pixel.clone());
    await tester.pump();
    expect(
      (current.downloads, current.decodes, next.downloads, imageCache.statusForKey(current).live),
      (0, 1, 1, true),
    );
  });

  testWidgets('when promoting a cached image, it should attach without another decode', (tester) async {
    prefetcher.update(requests: .sequential([.precache(current)]));
    current.frame.complete(pixel.clone());
    await tester.pump();
    prefetcher.update(requests: .sequential([.precache(current, keepAlive: true)]));
    await tester.pump();
    expect((current.decodes, imageCache.statusForKey(current).live, loaded.length), (1, true, 1));
  });

  for (final action in ['remove', 'downgrade', 'dispose']) {
    testWidgets('when asked to $action, it should release retention without evicting the image', (tester) async {
      prefetcher.update(requests: .sequential([.precache(current, keepAlive: true)]));
      current.frame.complete(pixel.clone());
      await tester.pump();
      if (action == 'dispose') {
        prefetcher.dispose();
      } else {
        prefetcher.update(requests: .sequential([if (action == 'downgrade') .precache(current)]));
      }
      await tester.pump();
      final status = imageCache.statusForKey(current);
      expect((status.live, status.keepAlive), (false, true));
    });
  }

  testWidgets('when a visible image recovers, it should retain the decoded frame on retry', (tester) async {
    prefetcher.update(requests: .sequential([.precache(current, keepAlive: true)]));
    current.frame.completeError(StateError('offline'));
    await tester.pump();
    current.frame = Completer<ImageInfo>()..complete(pixel.clone());
    await tester.pumpWidget(Image(image: current));
    await tester.pump();
    prefetcher.retry(current);
    await tester.pumpWidget(const SizedBox.shrink());
    imageCache.clear();
    expect((current.decodes, imageCache.statusForKey(current).live), (2, true));
  });

  testWidgets('when disposed during a decode, it should release the listener and ignore the result', (tester) async {
    prefetcher
      ..update(requests: .sequential([.precache(current, keepAlive: true), next.download]))
      ..dispose();
    current.frame.complete(pixel.clone());
    await tester.pump();
    expect((imageCache.statusForKey(current).live, loaded.length, next.downloads), (false, 0, 0));
  });

  testWidgets('when a decode fails, it should proceed without retrying on repeated updates', (tester) async {
    final requests = ImagePrefetcherRequests.sequential([.precache(current), next.download]);
    prefetcher.update(requests: requests);
    current.frame.completeError(StateError('bad data'));
    await tester.pump();
    prefetcher.update(requests: requests);
    expect((current.decodes, next.downloads, prefetcher.hasLoaded(current)), (1, 1, false));
  });

  testWidgets('when an in-flight retention is downgraded, it should release the decoded frame', (tester) async {
    current.file.complete();
    prefetcher.update(requests: .sequential([current.download]));
    await tester.pump();
    prefetcher
      ..update(requests: .sequential([.precache(current, keepAlive: true)]))
      ..update(requests: .sequential([.precache(current), next.download]));
    current.frame.complete(pixel.clone());
    await tester.pump();
    expect((imageCache.statusForKey(current).live, next.downloads), (false, 1));
  });
}
