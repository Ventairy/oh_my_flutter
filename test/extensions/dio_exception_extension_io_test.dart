@TestOn('vm')
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  final request = RequestOptions(path: '/items');

  group('DioException.isTransportInterruption', () {
    for (final cause in [
      const SocketException('Connection reset'),
      const HttpException('Connection closed before the full body was received'),
    ]) {
      test('when Dio wraps ${cause.runtimeType} as unknown, it should recognize the interruption', () {
        final failure = DioException(requestOptions: request, error: cause);

        expect(failure.isTransportInterruption, isTrue);
      });
    }
  });
}
