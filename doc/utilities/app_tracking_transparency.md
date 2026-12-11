# App Tracking Transparency

Use `AppTrackingTransparency` to manage your app’s tracking authorization on iPhone and iPad. Apple uses this permission for activities such as linking data across companies for advertising measurement. On other platforms, both operations return `AppTrackingTransparencyStatus.unsupported`.

## Explain why your app requests tracking

Add `NSUserTrackingUsageDescription` to your iOS app’s `Info.plist`. Apple displays this text in the system prompt. Write a reason that describes your app’s actual use. For example, an app that measures advertising might use the following entry.

```xml
<key>NSUserTrackingUsageDescription</key>
<string>We use this permission to measure which ads bring people to our app.</string>
```

## Request authorization

Call while the app is active and any other permission prompt has closed. Apple decides whether to show the prompt. A result of `notDetermined` means the user’s decision is still pending.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

Future<bool> requestTracking() async {
  final status = await AppTrackingTransparency().requestAuthorization();
  return status.isAuthorized;
}
```

## Read the current authorization

Use `await AppTrackingTransparency().authorizationStatus` to check silently, including after a user returns from Settings.

See the [API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/AppTrackingTransparency-class.html) and [Apple’s tracking guidance](https://developer.apple.com/support/user-privacy-and-data-use/).
