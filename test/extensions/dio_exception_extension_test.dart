import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  final request = RequestOptions(path: '/items');
  const offline = OfflineConnectionDioException(message: 'Offline');

  group('DioException.isTransportInterruption', () {
    for (final type in [
      DioExceptionType.connectionError,
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    ]) {
      test('when Dio reports ${type.name}, it should identify an interruption', () {
        final failure = DioException(requestOptions: request, type: type);

        expect(failure.isTransportInterruption, isTrue);
      });
    }

    test('when a download times out after HTTP 200, it should still count as interrupted', () {
      final failure = DioException(
        requestOptions: request,
        type: .receiveTimeout,
        response: Response<void>(requestOptions: request, statusCode: 200),
      );

      expect(failure.isTransportInterruption, isTrue);
    });

    for (final type in [
      DioExceptionType.cancel,
      DioExceptionType.badCertificate,
      DioExceptionType.transformTimeout,
    ]) {
      test('when Dio reports ${type.name}, it should exclude the failure', () {
        final failure = DioException(requestOptions: request, type: type);

        expect(failure.isTransportInterruption, isFalse);
      });
    }

    test('when Dio rejects HTTP 503, it should exclude the server error', () {
      final failure = DioException.badResponse(
        requestOptions: request,
        statusCode: 503,
        response: Response<void>(requestOptions: request, statusCode: 503),
      );

      expect(failure.isTransportInterruption, isFalse);
    });

    test('when an unknown failure wraps an offline error, it should recognize the interruption', () {
      final failure = DioException(requestOptions: request, error: offline);

      expect(failure.isTransportInterruption, isTrue);
    });

    test('when decoding a response fails, it should exclude the format error', () {
      final failure = DioException(requestOptions: request, error: const FormatException());

      expect(failure.isTransportInterruption, isFalse);
    });

    group('HTTP 410 with an offline marker', () {
      final rejection = Response<void>(requestOptions: request, statusCode: 410);

      test('when Dio reports an unknown failure, it should recognize the offline cause', () {
        final failure = DioException(requestOptions: request, response: rejection, error: offline);

        expect(failure.isTransportInterruption, isTrue);
      });

      test('when Dio reports a bad response, it should preserve the HTTP classification', () {
        final failure = DioException(requestOptions: request, type: .badResponse, response: rejection, error: offline);

        expect(failure.isTransportInterruption, isFalse);
      });
    });
  });
}
