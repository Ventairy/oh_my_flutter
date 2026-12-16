part of 'image_prefetcher.dart';

final class _ImagePrefetcherEntry {
  new({required this.request, required this.configuration});

  final ImageConfiguration configuration;
  ImagePrefetcherRequest request;
  ImagePrefetcherRequest? attempted;
  bool loaded = false;
  bool failed = false;
  VoidCallback? _unsubscribe;
  bool _retained = false;

  (ImageProvider<Object>, ImageConfiguration) get key => (request.image, configuration);

  bool get needsWork => attempted == null || request._requiresMoreThan(attempted!);

  void update(ImagePrefetcherRequest next) {
    request = next;
    if (!next._keepAlive && _retained) {
      release();
      attempted = ImagePrefetcherRequest.precache(next.image);
    }
  }

  Future<void> prepare() async {
    final target = request;
    attempted = target;
    failed = false;
    try {
      final download = target._download;
      if (download != null) {
        await download();
      } else {
        await _decode();
        if (!request._keepAlive) {
          release();
          attempted = ImagePrefetcherRequest.precache(request.image);
        } else {
          _retained = true;
          attempted = request;
        }
      }
      loaded = true;
    } on Object {
      failed = true;
      release();
    }
  }

  Future<void> _decode() {
    final stream = request.image.resolve(configuration);
    final ready = Completer<void>();
    final listener = ImageStreamListener(
      (image, _) {
        image.dispose();
        if (!ready.isCompleted) ready.complete();
      },
      onError: (error, stack) {
        if (!ready.isCompleted) ready.completeError(error, stack);
      },
    );
    _unsubscribe = () => stream.removeListener(listener);
    stream.addListener(listener);
    return ready.future;
  }

  void release() {
    _retained = false;
    _unsubscribe?.call();
    _unsubscribe = null;
  }
}
