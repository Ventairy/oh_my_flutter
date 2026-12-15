part of 'image_prefetcher.dart';

/// Chooses how a group of images should be prepared.
final class ImagePrefetcherRequests {
  /// Starts [requests] in list order, with at most [maxConcurrency] ordinary
  /// requests running at once. Supply a positive limit.
  const new concurrent(List<ImagePrefetcherRequest> requests, {required int maxConcurrency})
    : assert(maxConcurrency > 0, 'maxConcurrency must be positive.'),
      _requests = requests,
      _maxConcurrency = maxConcurrency;

  /// Prepares [requests] one at a time in list order, continuing after failures.
  const new sequential(List<ImagePrefetcherRequest> requests) : _requests = requests, _maxConcurrency = 1;

  final List<ImagePrefetcherRequest> _requests;
  final int _maxConcurrency;
}
