import 'package:dio/dio.dart';

import '../object_extension.dart';
import 'transport_errors_stub.dart' if (dart.library.io) 'transport_errors_io.dart';

/// Helps apps choose how to handle failed Dio requests.
///
/// See the [Dio error guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/networking/dio_exception_extension.md).
extension DioExceptionExtension on DioException {
  /// Whether a connection failure or timeout interrupted the transfer.
  ///
  /// Includes timeouts while connecting, sending, or receiving. An attached
  /// response does not change the result. HTTP rejections, cancellations,
  /// certificate failures, and transformation timeouts return false.
  ///
  /// For [DioExceptionType.unknown], only a wrapped offline error or, on
  /// native platforms, a `SocketException` or `HttpException` counts.
  ///
  /// The server may already have processed the request. Check whether it
  /// is safe to repeat before retrying.
  bool get isTransportInterruption => switch (type) {
    .connectionError || .connectionTimeout || .sendTimeout || .receiveTimeout => true,
    .unknown => isOfflineConnectionDioException || TransportErrors.isNativeInterruption(error),
    .badCertificate || .badResponse || .cancel || .transformTimeout => false,
  };
}
