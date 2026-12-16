import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '_test_image.dart';

void main() {
  for (final limit in [0, -1]) {
    test('when concurrency is $limit, it should reject the invalid limit', () {
      expect(() => ImagePrefetcherRequests.concurrent([], maxConcurrency: limit), throwsAssertionError);
    });
  }

  for (final limit in [1, 2, 3]) {
    test('when the limit is $limit, it should fill available slots in order', () async {
      final starts = <int>[];
      final images = List.generate(5, (index) => TestImage(onStart: () => starts.add(index)));
      final requests = images.map((image) => image.download).toList();
      final prefetcher = ImagePrefetcher();
      addTearDown(prefetcher.dispose);
      prefetcher.update(
        requests: limit == 1 ? .sequential(requests) : .concurrent(requests, maxConcurrency: limit),
      );
      final initial = [...starts];
      images.first.file.complete();
      await Future<void>.delayed(Duration.zero);
      expect((initial.join(), starts.join()), ('012'.substring(0, limit), '0123'.substring(0, limit + 1)));
    });
  }

  test('when the original list changes, it should keep the submitted requests', () async {
    final first = TestImage();
    final second = TestImage();
    final requests = [first.download, second.download];
    final prefetcher = ImagePrefetcher();
    addTearDown(prefetcher.dispose);
    prefetcher.update(requests: .sequential(requests));
    requests.clear();
    first.file.complete();
    await Future<void>.delayed(Duration.zero);
    expect(second.downloads, 1);
  });
}
