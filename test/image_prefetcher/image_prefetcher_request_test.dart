import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '_test_image.dart';

void main() {
  test('when preparing a decoded image, it should preserve its display provider', () {
    final image = TestImage();
    expect(ImagePrefetcherRequest.precache(image).image, same(image));
  });

  test('when preparing a file, it should preserve its display provider', () {
    final image = TestImage();
    expect(image.download.image, same(image));
  });

  test('when downloading a file, it should leave decoding to the consumer', () async {
    final image = TestImage();
    final prefetcher = ImagePrefetcher();
    addTearDown(prefetcher.dispose);
    prefetcher.update(requests: .sequential([image.download]));
    image.file.complete();
    await Future<void>.delayed(Duration.zero);
    expect((image.downloads, image.decodes, prefetcher.hasLoaded(image)), (1, 0, true));
  });
}
