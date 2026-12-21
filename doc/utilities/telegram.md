# Telegram

Use `Telegram` to interact with a Telegram account by username.

## Read a username

`parse` accepts surrounding whitespace and an optional leading `@`. The
`username` property preserves the original case without the prefix.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

final organizer = Telegram.parse('@event_host');
```

Use `Telegram.tryParse(input)` for user input. It returns `null` where
`parse` would throw a `FormatException`. Both follow `isValidTelegramUsername`
and reject reserved paths such as `share`. Parsing cannot verify account ownership
or availability.

## Open a chat

Call `chat()` to open the conversation, or supply plain text in `message` to
prefill a draft in a chat where the user can write.

```dart
final opened = await organizer.chat(message: 'Is Saturday still available?');
```

Telegram or the browser handles the link. A `true` result means the launch
request was accepted. The user chooses whether to send the message.
Handle `false` or a platform exception by offering another way to reach the
recipient.

See the [Telegram API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/Telegram-class.html).
