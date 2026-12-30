import 'dart:io';

/// Identifies transport failures specific to the current platform.
abstract final class TransportErrors {
  /// Recognizes socket and HTTP exceptions wrapped by Dio.
  static bool isNativeInterruption(Object? cause) => cause is SocketException || cause is HttpException;
}
