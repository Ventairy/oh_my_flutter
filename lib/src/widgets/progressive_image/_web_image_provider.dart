part of 'progressive_image.dart';

// Flutter's Image can display HTML-backed frames that expose no ui.Image.
// Reattach to the winning stream without looking up or loading its URL again.
@immutable
final class _WebImageProvider extends ImageProvider<ImageStreamCompleter> {
  const new(this.completer);

  final ImageStreamCompleter completer;

  @override
  Future<ImageStreamCompleter> obtainKey(ImageConfiguration configuration) => SynchronousFuture(completer);

  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    ImageStreamCompleter key,
    ImageErrorListener handleError,
  ) => stream.setCompleter(key);
}
