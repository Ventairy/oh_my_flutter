# Handle Dio request failures

Use `DioExceptionExtension` to decide what your app should offer when a
request fails.

## Recognize an interrupted transfer

A reader can show a reload button if an article stops downloading. In this
example, only an interruption returns `null`. The caller receives the full
response on success and can handle other failures separately.

```dart
import 'package:dio/dio.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

Future<Response<String>?> loadArticle(Dio dio) async {
  try {
    return await dio.get<String>('/article');
  } on DioException catch (error) {
    if (error.isTransportInterruption) return null;
    rethrow;
  }
}
```

The getter works without an interceptor. It uses the Dio failure type even
when a response is attached.

| Failure reported by Dio                                                             | `isTransportInterruption` |
| ----------------------------------------------------------------------------------- | ------------------------- |
| Connection failure or timeout while connecting, sending, or receiving               | `true`                    |
| Unknown failure wrapping an `OfflineConnectionDioException`                         | `true`                    |
| Unknown failure wrapping a `SocketException` or `HttpException` on native platforms | `true`                    |
| Other unknown failure                                                               | `false`                   |
| Rejected HTTP status, even with an offline marker                                   | `false`                   |
| Cancellation, certificate failure, or response transformation timeout               | `false`                   |

## Choose a recovery action

A server can save a change before the connection drops. Before repeating a
write, check whether the server already processed it or supports safe retries.

An HTTP 503 response can also warrant a retry. Handle that status separately
when the operation is safe to repeat.

A timeout alone cannot tell you whether the device is offline. Use the
[offline error check](offline_errors.md) for a connectivity message.

See the [DioExceptionExtension API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/DioExceptionExtension.html).
