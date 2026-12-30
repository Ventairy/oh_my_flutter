/// Identifies transport failures specific to the current platform.
abstract final class TransportErrors {
  /// Returns false on platforms without native socket or HTTP exceptions.
  static bool isNativeInterruption(Object? cause) => false;
}
