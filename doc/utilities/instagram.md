# Instagram

Use `Instagram` to interact with an Instagram account by username.

## Read a username

`parse` accepts surrounding whitespace and an optional leading `@`. The
`username` property preserves the original case without the prefix.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

final photographer = Instagram.parse('@studio.example');
```

Use `Instagram.tryParse(input)` for user input. It returns `null` where
`parse` would throw a `FormatException`. Both follow `isValidInstagramUsername`
and reject reserved paths such as `direct`.

## Open a profile

Call `openProfile()` to show the account in Instagram or a browser.

```dart
final opened = await photographer.openProfile();
```

A `true` result means the launch request was accepted. The account may still
be private or unavailable. Handle `false` or a platform exception by offering
another way to view the profile.

See the [Instagram API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/Instagram-class.html).
