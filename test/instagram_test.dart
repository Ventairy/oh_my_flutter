import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  for (final input in ['User_name', '  @User_name  ']) {
    test('when parsing "$input", it should preserve username casing without the prefix', () {
      expect(Instagram.parse(input).username, 'User_name');
    });
  }

  for (final input in ['@direct', '@@user', 'a/b', '']) {
    test('when "$input" is invalid, it should reject it', () {
      expect(() => Instagram.parse(input), throwsFormatException);
    });

    test('when trying to parse "$input", it should return null', () {
      expect(Instagram.tryParse(input), isNull);
    });
  }

  test('when opening an account, it should target the username', () async {
    final links = <Uri>[];
    final account = Instagram.test(
      '@User_name',
      launcher: (uri) async {
        links.add(uri);
        return true;
      },
    );
    await account.openProfile();
    expect(links.single.toString(), 'https://www.instagram.com/User_name/');
  });

  for (final accepted in [true, false]) {
    test('when the launcher reports $accepted, it should return $accepted', () async {
      final account = Instagram.test('User_name', launcher: (_) async => accepted);
      expect(await account.openProfile(), accepted);
    });
  }

  test('when the launcher throws, it should preserve the error', () {
    final account = Instagram.test('User_name', launcher: (_) async => throw StateError('Unavailable'));
    expect(account.openProfile(), throwsStateError);
  });
}
