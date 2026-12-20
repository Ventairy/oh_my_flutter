import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '../image_prefetcher/_test_image.dart';

void main() {
  late ImageInfo small;
  late ImageInfo large;
  late TestImage primary;
  late TestImage preview;
  late TestImage fallback;

  setUpAll(() async {
    small = ImageInfo(image: await createTestImage(width: 16, cache: false));
    large = ImageInfo(image: await createTestImage(width: 64, cache: false));
  });

  tearDownAll(() {
    small.dispose();
    large.dispose();
  });

  setUp(() {
    primary = TestImage();
    preview = TestImage();
    fallback = TestImage();
  });

  Future<void> warm(WidgetTester tester, {required TestImage image, required ImageInfo frame}) async {
    image.resolve(.empty);
    image.frame.complete(frame.clone());
    await tester.pumpAndSettle();
  }

  int? width(WidgetTester tester) => tester.allRenderObjects.whereType<RenderImage>().singleOrNull?.image?.width;

  testWidgets('when the ranking is empty, it should explain the required input', (tester) async {
    await tester.pumpWidget(const ProgressiveImage(ranking: []));
    expect(tester.takeException(), isA<AssertionError>());
  });

  testWidgets('when the primary is cached, it should show it immediately and skip previews', (tester) async {
    await warm(tester, image: primary, frame: large);
    var lookups = 0;
    final thumbnail = _ImageSource((_) async {
      lookups++;
      return preview;
    });
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, thumbnail]));
    expect((width(tester), lookups, primary.decodes), (64, 0, 1));
  });

  testWidgets('when all images are cold, it should load only the first provider', (tester) async {
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, preview, fallback]));
    expect((primary.decodes, preview.decodes, fallback.decodes), (1, 0, 0));
  });

  testWidgets('when a parent rebuilds with the same ranking, it should reuse both lookups', (tester) async {
    final lookups = <TestImage>[];
    _ImageSource source(TestImage image) => _ImageSource((_) async {
      lookups.add(image);
      return image;
    });
    final original = source(primary);
    final thumbnail = source(preview);
    for (final alignment in [Alignment.center, Alignment.topLeft]) {
      await tester.pumpWidget(ProgressiveImage(ranking: [original, thumbnail], alignment: alignment));
    }
    expect(lookups, [primary, preview]);
  });

  testWidgets('when only previews change, it should keep a loaded primary even after cache eviction', (tester) async {
    await warm(tester, image: primary, frame: large);
    var loads = 0;
    for (final thumbnail in [preview, fallback]) {
      await tester.pumpWidget(ProgressiveImage(ranking: [primary, thumbnail], onLoaded: () => loads++));
      imageCache.evict(primary);
    }
    expect((width(tester), loads, primary.decodes), (64, 1, 1));
  });

  testWidgets('when only previews change, it should keep the pending primary and show the new thumbnail', (
    tester,
  ) async {
    await warm(tester, image: preview, frame: small);
    await warm(tester, image: fallback, frame: large);
    var requests = 0;
    final original = _ImageSource((_) async {
      requests++;
      return primary;
    });
    await tester.pumpWidget(ProgressiveImage(ranking: [original, preview]));
    final first = width(tester);
    await tester.pumpWidget(ProgressiveImage(ranking: [original, fallback]));
    expect((first, width(tester), requests), (16, 64, 1));
  });

  testWidgets('when a slow preview key resolves after a better frame, it should leave that preview inactive', (
    tester,
  ) async {
    await warm(tester, image: fallback, frame: small);
    final key = Completer<TestImage>();
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, _ImageSource((_) => key.future)]));
    primary.frame.complete(large.clone());
    await tester.pumpAndSettle();
    key.complete(fallback);
    await tester.pumpAndSettle();
    expect((width(tester), imageCache.statusForKey(fallback).live), (64, false));
  });

  testWidgets('when a row is recycled before key resolution, it should skip the obsolete decode', (tester) async {
    final key = Completer<TestImage>();
    await tester.pumpWidget(ProgressiveImage(ranking: [_ImageSource((_) => key.future)]));
    await tester.pumpWidget(ProgressiveImage(ranking: [fallback]));
    key.complete(primary);
    await tester.pumpAndSettle();
    expect((primary.decodes, fallback.decodes), (0, 1));
  });

  testWidgets('when an old preview key resolves after recycling, it should leave that photo inactive', (tester) async {
    final key = Completer<TestImage>();
    await warm(tester, image: preview, frame: small);
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, _ImageSource((_) => key.future)]));
    await tester.pumpWidget(ProgressiveImage(ranking: [fallback, primary]));
    key.complete(preview);
    await tester.pumpAndSettle();
    expect((width(tester), imageCache.statusForKey(preview).live), (null, false));
  });

  testWidgets('when a preview leaves memory before its key resolves, it should skip the missing image', (tester) async {
    final key = Completer<TestImage>();
    await warm(tester, image: preview, frame: small);
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, _ImageSource((_) => key.future)]));
    imageCache.evict(preview);
    key.complete(preview);
    await tester.pumpAndSettle();
    expect((width(tester), preview.decodes), (null, 1));
  });

  testWidgets('when a preview upgrades, it should keep one accessible image at the requested size', (tester) async {
    final key = Completer<TestImage>();
    await warm(tester, image: preview, frame: small);
    await tester.pumpWidget(
      Center(
        child: ProgressiveImage(
          ranking: [primary, _ImageSource((_) => key.future)],
          width: 90,
          height: 60,
          fit: .cover,
          alignment: .topRight,
          filterQuality: .low,
        ),
      ),
    );
    final waiting = tester.getSize(find.byType(ProgressiveImage));
    final images = find.semantics.byPredicate((node) => node.getSemanticsData().flagsCollection.isImage);
    (int?, Size, BoxFit?, AlignmentGeometry, FilterQuality, int) frame() {
      final image = tester.allRenderObjects.whereType<RenderImage>().single;
      return (
        image.image?.width,
        image.size,
        image.fit,
        image.alignment,
        image.filterQuality,
        images.evaluate().length,
      );
    }

    key.complete(preview);
    await tester.pumpAndSettle();
    final thumbnail = frame();
    primary.frame.complete(large.clone());
    await tester.pumpAndSettle();
    const bounds = Size(90, 60);
    expect(
      [waiting, thumbnail, frame()],
      [
        bounds,
        (16, bounds, BoxFit.cover, Alignment.topRight, FilterQuality.low, 1),
        (64, bounds, BoxFit.cover, Alignment.topRight, FilterQuality.low, 1),
      ],
    );
  });

  testWidgets('when a frame leaves the screen, it should release the associated stream', (tester) async {
    await warm(tester, image: preview, frame: small);
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, preview]));
    final initial = width(tester);
    primary.frame.complete(large.clone());
    await tester.pumpAndSettle();
    final upgraded = (width(tester), imageCache.statusForKey(preview).live);
    await tester.pumpWidget(const SizedBox());
    expect((initial, upgraded, imageCache.statusForKey(primary).live), (16, (64, false), false));
  });

  for (final useTickerMode in [true, false]) {
    final setting = useTickerMode ? 'TickerMode' : 'accessibility settings';
    testWidgets('when $setting pauses animation, it should show the first frame and stop listening', (tester) async {
      final image = ProgressiveImage(ranking: [primary]);
      await tester.pumpWidget(
        useTickerMode
            ? TickerMode(enabled: false, child: image)
            : MediaQuery(data: const MediaQueryData(disableAnimations: true), child: image),
      );
      primary.frame.complete(large.clone());
      await tester.pumpAndSettle();
      expect((width(tester), imageCache.statusForKey(primary).live), (64, false));
    });
  }

  testWidgets('when a warm image is paused and evicted, it should resume and release safely', (tester) async {
    await warm(tester, image: primary, frame: large);
    final image = ProgressiveImage(ranking: [primary]);
    await tester.pumpWidget(TickerMode(enabled: false, child: image));
    imageCache.evict(primary);
    await tester.pump();
    await tester.pumpWidget(TickerMode(enabled: true, child: image));
    final resumed = width(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    expect((resumed, tester.takeException()), (64, null));
  });

  testWidgets('when a lower choice changes, it should keep the visible preview across eviction', (tester) async {
    await warm(tester, image: preview, frame: small);
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, preview]));
    imageCache.evict(preview);
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, preview, fallback]));
    expect(width(tester), 16);
  });

  testWidgets('when a photo fails after its first frame, it should show the preview until retry succeeds', (
    tester,
  ) async {
    await warm(tester, image: preview, frame: small);
    final stream = _PhotoStream();
    imageCache.putIfAbsent(primary, () => stream);
    var loads = 0;
    late VoidCallback retry;
    await tester.pumpWidget(
      ProgressiveImage(
        ranking: [primary, preview],
        onLoaded: () => loads++,
        onError: (_, _, callback) => retry = callback,
      ),
    );
    stream.show(large.clone());
    await tester.pumpAndSettle();
    final initial = width(tester);
    imageCache.evict(primary);
    stream.fail();
    await tester.pumpAndSettle();
    final failed = width(tester);
    retry();
    await tester.pump();
    final pending = width(tester);
    primary.frame.complete(large.clone());
    await tester.pumpAndSettle();
    expect((initial, failed, pending, width(tester), loads), (64, 16, 16, 64, 2));
  });

  testWidgets('when the displayed image grows, it should report the same primary only once', (tester) async {
    await warm(tester, image: primary, frame: large);
    var loads = 0;
    for (final size in [40.0, 80.0]) {
      await tester.pumpWidget(ProgressiveImage(ranking: [primary], width: size, height: size, onLoaded: () => loads++));
    }
    expect((loads, primary.decodes), (1, 1));
  });

  testWidgets('when pixel density changes, it should ignore failures from the previous variant', (tester) async {
    final source = _ImageSource((config) async => config.devicePixelRatio == 1 ? primary : fallback);
    var errors = 0;
    var loads = 0;
    for (final density in [1.0, 2.0]) {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(devicePixelRatio: density),
          child: ProgressiveImage(ranking: [source], onLoaded: () => loads++, onError: (_, _, _) => errors++),
        ),
      );
    }
    fallback.frame.complete(large.clone());
    await tester.pumpAndSettle();
    primary.frame.completeError(StateError('disconnected'));
    await tester.pumpAndSettle();
    expect((width(tester), loads, errors), (64, 1, 0));
  });

  testWidgets('when previews are pending, it should upgrade by rank and report only the primary', (tester) async {
    preview.resolve(.empty);
    fallback.resolve(.empty);
    var loads = 0;
    Widget buildImage() => ProgressiveImage(ranking: [primary, preview, fallback], onLoaded: () => loads++);
    await tester.pumpWidget(buildImage());
    fallback.frame.complete(large.clone());
    await tester.pumpAndSettle();
    final first = (width(tester), loads);
    preview.frame.complete(small.clone());
    await tester.pumpAndSettle();
    final second = (width(tester), loads);
    primary.frame.complete(large.clone());
    await tester.pumpAndSettle();
    await tester.pumpWidget(buildImage());
    expect(
      [first, second, (width(tester), loads), (preview.decodes, fallback.decodes)],
      [(64, 0), (16, 0), (64, 1), (1, 1)],
    );
  });

  testWidgets('when a lower rank arrives late, it should keep the better preview', (tester) async {
    preview.resolve(.empty);
    fallback.resolve(.empty);
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, preview, fallback]));
    preview.frame.complete(small.clone());
    await tester.pumpAndSettle();
    fallback.frame.complete(large.clone());
    await tester.pumpAndSettle();
    expect(width(tester), 16);
  });

  testWidgets('when a preview fails, it should silently keep the cached fallback', (tester) async {
    preview.resolve(.empty);
    await warm(tester, image: fallback, frame: small);
    var errors = 0;
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, preview, fallback], onError: (_, _, _) => errors++));
    preview.frame.completeError(StateError('preview'));
    await tester.pumpAndSettle();
    expect((width(tester), errors), (16, 0));
  });

  testWidgets('when retrying, it should preserve the preview and allow one retry per failure', (tester) async {
    await warm(tester, image: preview, frame: small);
    final retries = <VoidCallback>[];
    Widget buildImage() => ProgressiveImage(ranking: [primary, preview], onError: (_, _, retry) => retries.add(retry));
    await tester.pumpWidget(buildImage());
    final widths = [width(tester)];
    for (var attempt = 0; attempt < 2; attempt++) {
      primary.frame.completeError(StateError('offline'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(buildImage());
      widths.add(width(tester));
      primary.frame = Completer<ImageInfo>();
      retries.last();
      retries.last();
      await tester.pumpAndSettle();
      widths.add(width(tester));
    }
    primary.frame.complete(large.clone());
    await tester.pumpAndSettle();
    widths.add(width(tester));
    expect([retries.length, primary.decodes, ...widths], [2, 3, 16, 16, 16, 16, 16, 64]);
  });

  testWidgets('when changing photos, it should keep only explicitly ranked previews', (tester) async {
    await tester.pumpWidget(ProgressiveImage(ranking: [preview]));
    preview.frame.complete(small.clone());
    await tester.pumpAndSettle();
    // Simulate memory pressure. The visible frame is still live, but has no cache entry.
    imageCache.clear();
    await tester.pumpWidget(ProgressiveImage(ranking: [primary, preview]));
    final related = width(tester);
    await tester.pumpWidget(ProgressiveImage(ranking: [fallback]));
    primary.frame.complete(large.clone());
    await tester.pumpAndSettle();
    expect((related, width(tester)), (16, null));
  });

  testWidgets('when replaced or disposed, it should ignore old retries', (tester) async {
    late VoidCallback retry;
    for (final image in [primary, preview]) {
      await tester.pumpWidget(ProgressiveImage(ranking: [image], onError: (_, _, callback) => retry = callback));
      image.frame.completeError(StateError('offline'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(image == primary ? ProgressiveImage(ranking: [fallback]) : const SizedBox());
      retry();
      await tester.pumpAndSettle();
    }
    expect((primary.decodes, fallback.decodes, preview.decodes), (1, 1, 1));
  });
}

class _ImageSource extends ImageProvider<TestImage> {
  const new(this.keyFor);

  final Future<TestImage> Function(ImageConfiguration) keyFor;

  @override
  Future<TestImage> obtainKey(ImageConfiguration configuration) => keyFor(configuration);

  @override
  ImageStreamCompleter loadImage(TestImage key, ImageDecoderCallback decode) => key.loadImage(key, decode);
}

class _PhotoStream extends ImageStreamCompleter {
  void show(ImageInfo frame) => setImage(frame);
  void fail() => reportError(exception: StateError('Gone'));
}
