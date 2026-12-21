import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  for (final input in ['User_name', '  @User_name  ']) {
    test('when parsing "$input", it should preserve username casing without the prefix', () {
      expect(Telegram.parse(input).username, 'User_name');
    });
  }

  for (final input in ['@share', '@@user', 'a/b', '']) {
    test('when "$input" is invalid, it should reject it', () {
      expect(() => Telegram.parse(input), throwsFormatException);
    });

    test('when trying to parse "$input", it should return null', () {
      expect(Telegram.tryParse(input), isNull);
    });
  }

  test('when opening an account, it should target the username', () async {
    final links = <Uri>[];
    final account = Telegram.test(
      '@User_name',
      launcher: (uri) async {
        links.add(uri);
        return true;
      },
    );
    await account.chat();
    expect(links.single.toString(), 'https://t.me/User_name');
  });

  for (final accepted in [true, false]) {
    test('when the launcher reports $accepted, it should return $accepted', () async {
      final account = Telegram.test('User_name', launcher: (_) async => accepted);
      expect(await account.chat(), accepted);
    });
  }

  test('when the launcher throws, it should preserve the error', () {
    final account = Telegram.test('User_name', launcher: (_) async => throw StateError('Unavailable'));
    expect(account.chat(), throwsStateError);
  });

  test('when a chat has a draft, it should encode text exactly once', () async {
    final links = <Uri>[];
    final account = Telegram.test(
      'User_name',
      launcher: (uri) async {
        links.add(uri);
        return true;
      },
    );
    await account.chat(message: 'Olá & + %20\n👋');
    expect(links.single.toString(), 'https://t.me/User_name?text=Ol%C3%A1%20%26%20%2B%20%2520%0A%F0%9F%91%8B');
  });

  test('when the draft is empty, it should omit the query', () async {
    final account = Telegram.test('User_name', launcher: (uri) async => !uri.hasQuery);
    expect(await account.chat(message: ''), isTrue);
  });
}
