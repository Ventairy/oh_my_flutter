import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '_test_image.dart';

void main() {
  late ImagePrefetcher prefetcher;
  late TestImage a;
  late TestImage b;
  late TestImage c;
  late TestImage d;
  late List<String> starts;
  late List<ImageProvider<Object>> loaded;

  setUp(() {
    starts = [];
    loaded = [];
    prefetcher = ImagePrefetcher(onLoaded: loaded.add);
    a = TestImage(onStart: () => starts.add('a'));
    b = TestImage(onStart: () => starts.add('b'));
    c = TestImage(onStart: () => starts.add('c'));
    d = TestImage(onStart: () => starts.add('d'));
  });

  tearDown(() => prefetcher.dispose());

  test('when clearing a selection, it should discard pending work and suppress obsolete results', () async {
    prefetcher
      ..update(requests: .sequential([a.download, b.download]))
      ..update(requests: const .sequential([]));
    a.file.complete();
    await Future<void>.delayed(Duration.zero);
    expect((starts.join(), loaded.length, prefetcher.hasLoaded(a)), ('a', 0, false));
  });

  test('when reordering pending work, it should use the latest order and skip removed requests', () async {
    prefetcher
      ..update(requests: .sequential([a.download, b.download, c.download, d.download]))
      ..update(requests: .sequential([a.download, d.download, c.download]));
    a.file.complete();
    await Future<void>.delayed(Duration.zero);
    expect(starts, ['a', 'd']);
  });

  test('when changing to sequential work, it should let active downloads drain', () async {
    prefetcher
      ..update(requests: .concurrent([a.download, b.download, c.download], maxConcurrency: 2))
      ..update(requests: .sequential([a.download, b.download, c.download]));
    b.file.complete();
    await Future<void>.delayed(Duration.zero);
    final before = starts.join();
    a.file.complete();
    await Future<void>.delayed(Duration.zero);
    expect((before, starts.join()), ('ab', 'abc'));
  });

  test('when priority fails, it should unblock requests without retrying on rebuild', () async {
    void update() =>
        prefetcher.update(priority: a.download, requests: .concurrent([b.download, c.download], maxConcurrency: 2));
    update();
    final before = starts.join();
    a.file.completeError(StateError('offline'));
    await Future<void>.delayed(Duration.zero);
    update();
    expect((before, starts.join(), prefetcher.hasLoaded(a)), ('a', 'abc', false));
  });

  test('when promoting a running download, it should block new work until that download finishes', () async {
    prefetcher
      ..update(requests: .concurrent([a.download, b.download], maxConcurrency: 2))
      ..update(priority: b.download, requests: .concurrent([c.download], maxConcurrency: 2));
    a.file.complete();
    await Future<void>.delayed(Duration.zero);
    final before = starts.join();
    b.file.complete();
    await Future<void>.delayed(Duration.zero);
    expect((before, starts.join()), ('ab', 'abc'));
  });

  test('when dropping priority, it should allow other requests in free slots', () {
    prefetcher
      ..update(priority: a.download, requests: .sequential([b.download]))
      ..update(requests: .concurrent([a.download, b.download], maxConcurrency: 2));
    expect(starts, ['a', 'b']);
  });

  test('when identical requests repeat, it should notify only once until removed', () async {
    final requests = ImagePrefetcherRequests.sequential([a.download, a.download]);
    prefetcher
      ..update(requests: requests)
      ..update(requests: requests);
    a.file.complete();
    await Future<void>.delayed(Duration.zero);
    prefetcher.update(requests: requests);
    final before = (a.downloads, loaded.length);
    prefetcher
      ..update(requests: const .sequential([]))
      ..update(requests: requests);
    await Future<void>.delayed(Duration.zero);
    expect((before, a.downloads, loaded.length), ((1, 1), 2, 2));
  });

  test('when retrying, it should restart only failed desired images', () async {
    var attempts = 0;
    final requests = ImagePrefetcherRequests.sequential([
      .download(
        image: a,
        download: () {
          if (++attempts == 1) throw StateError('offline');
          return a.file.future;
        },
      ),
    ]);
    prefetcher.update(requests: requests);
    await Future<void>.delayed(Duration.zero);
    prefetcher
      ..retry(b)
      ..retry(a)
      ..retry(a);
    a.file.complete();
    await Future<void>.delayed(Duration.zero);
    prefetcher.retry(a);
    expect((attempts, prefetcher.hasLoaded(a)), (2, true));
  });

  test('when a failed image returns after removal, it should try again', () async {
    prefetcher.update(requests: .sequential([a.download]));
    a.file.completeError(StateError('offline'));
    await Future<void>.delayed(Duration.zero);
    prefetcher
      ..update(requests: const .sequential([]))
      ..update(requests: .sequential([a.download]));
    await Future<void>.delayed(Duration.zero);
    expect(a.downloads, 2);
  });

  test('when the callback changes the selection, it should start only the new pending work', () async {
    prefetcher.dispose();
    prefetcher = ImagePrefetcher(onLoaded: (_) => prefetcher.update(requests: .sequential([c.download])))
      ..update(requests: .sequential([a.download, b.download]));
    a.file.complete();
    await Future<void>.delayed(Duration.zero);
    expect(starts, ['a', 'c']);
  });

  test('when disposed during a download, it should suppress completions and pending work', () async {
    prefetcher
      ..update(requests: .sequential([a.download, b.download]))
      ..dispose();
    a.file.complete();
    await Future<void>.delayed(Duration.zero);
    expect((starts.join(), loaded.length), ('a', 0));
  });

  test('when providers are equivalent, it should distinguish only different resize variants', () async {
    ImagePrefetcherRequest resized(int width) => .download(
      image: ResizeImage(const NetworkImage('https://example.com/a'), width: width),
      download: () async => starts.add('$width'),
    );
    prefetcher.update(requests: .sequential([resized(128), resized(128), resized(256)]));
    await Future<void>.delayed(Duration.zero);
    expect(starts, ['128', '256']);
  });

  test('when configuration changes, it should prepare again for the new configuration', () async {
    a.file.complete();
    final requests = ImagePrefetcherRequests.sequential([a.download]);
    prefetcher.update(requests: requests);
    await Future<void>.delayed(Duration.zero);
    prefetcher.update(requests: requests, configuration: const ImageConfiguration(devicePixelRatio: 2));
    await Future<void>.delayed(Duration.zero);
    expect(a.downloads, 2);
  });

  test('when a download starts a new selection, it should honor the new priority immediately', () {
    final redirect = TestImage(
      onStart: () {
        prefetcher.update(priority: a.download, requests: .sequential([b.download]));
      },
    );
    prefetcher.update(requests: .concurrent([redirect.download, c.download], maxConcurrency: 3));
    expect(starts, ['a']);
  });

  test('when a completion callback disposes the prefetcher, it should discard remaining requests', () async {
    final owner = ImagePrefetcher(onLoaded: (_) => prefetcher.dispose());
    prefetcher.dispose();
    prefetcher = owner..update(requests: .sequential([a.download, b.download]));
    a.file.complete();
    await Future<void>.delayed(Duration.zero);
    expect(starts, ['a']);
  });
}
