/// Signals that a retryable operation was canceled before delivering its result.
final class RetryCanceledException implements Exception {
  /// Creates a cancellation signal for an interrupted retry cycle.
  const new();

  @override
  String toString() => 'The retry operation was canceled.';
}
