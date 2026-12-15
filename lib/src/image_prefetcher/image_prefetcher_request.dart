part of 'image_prefetcher.dart';

/// Chooses how far to prepare one image before it appears.
final class ImagePrefetcherRequest {
  /// Decodes [image] ahead of display. Set `keepAlive` to keep it ready
  /// until the request is removed or replaced without retention.
  ///
  /// Reserve retention for a small number of images that fit in memory.
  const new precache(this.image, {this._keepAlive = false}) : _download = null;

  /// Saves the file for [image] without decoding it.
  ///
  /// Supply a `download` that populates the same cache used by [image].
  /// Complete normally once the file is available or throw on failure.
  const new download({required this.image, required Future<void> Function() this._download}) : _keepAlive = false;

  /// The provider to use when displaying this image.
  final ImageProvider<Object> image;

  final Future<void> Function()? _download;
  final bool _keepAlive;

  bool _requiresMoreThan(ImagePrefetcherRequest other) =>
      (_keepAlive && !other._keepAlive) || (_download == null && other._download != null);
}
