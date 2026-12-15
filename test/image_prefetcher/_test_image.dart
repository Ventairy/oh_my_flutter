import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

class TestImage extends ImageProvider<TestImage> {
  new({this.onStart});

  final VoidCallback? onStart;
  late final file = Completer<void>();
  late Completer<ImageInfo> frame = Completer<ImageInfo>();
  int downloads = 0;
  int decodes = 0;

  ImagePrefetcherRequest get download => .download(
    image: this,
    download: () {
      downloads++;
      onStart?.call();
      return file.future;
    },
  );

  @override
  Future<TestImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(TestImage key, ImageDecoderCallback decode) {
    decodes++;
    onStart?.call();
    // Match NetworkImage, which removes a failed load from Flutter's cache.
    return OneFrameImageStreamCompleter(
      frame.future.onError<Object>((error, stack) {
        imageCache.evict(key);
        Error.throwWithStackTrace(error, stack);
      }),
    );
  }
}
