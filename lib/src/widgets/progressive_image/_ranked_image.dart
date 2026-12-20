part of 'progressive_image.dart';

class _RankedImage {
  new({required this.stream, required this.listener});

  final ImageStream stream;
  final ImageStreamListener listener;
  ImageStreamCompleterHandle? _handle;

  void listen() {
    // A cached frame can pause this subscription inside addListener.
    final previous = _handle;
    _handle = null;
    stream.addListener(listener);
    previous?.dispose();
  }

  void pause() {
    _handle = stream.completer!.keepAlive();
    stream.removeListener(listener);
  }

  void resume() {
    if (_handle != null) listen();
  }

  void dispose() {
    if (_handle != null) {
      _handle!.dispose();
      return;
    }
    stream.removeListener(listener);
  }
}
