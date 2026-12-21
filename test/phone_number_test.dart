import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter/src/gen/sms/sms.g.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('PhoneNumber.message', () {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.oh_my_flutter.SmsHostApi.openSms',
      SmsHostApi.pigeonChannelCodec,
    );
    tearDown(() {
      messenger.setMockDecodedMessageHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    });

    for (final platform in TargetPlatform.values) {
      group(platform.name, () {
        setUp(() => debugDefaultTargetPlatformOverride = platform);
        if (!kIsWeb && (platform == TargetPlatform.android || platform == TargetPlatform.iOS)) {
          for (final message in [null, '', 'Olá & + %20\n👋']) {
            test('when composing with "$message", it should pass the number and optional body', () async {
              Object? arguments;
              messenger.setMockDecodedMessageHandler(channel, (request) async {
                arguments = request;
                return [true];
              });
              await PhoneNumber.parse('+1 (202) 555-0123').message(body: message);
              expect(arguments, ['+12025550123', if (message == '') null else message]);
            });
          }
          for (final accepted in [true, false]) {
            test('when the composer reports $accepted, it should return $accepted', () async {
              messenger.setMockDecodedMessageHandler(channel, (_) async => [accepted]);
              expect(await PhoneNumber.parse('+12025550123').message(), accepted);
            });
          }
          test('when native composition throws, it should preserve the platform error', () {
            messenger.setMockDecodedMessageHandler(channel, (_) async => ['error', 'Unavailable', null]);
            expect(PhoneNumber.parse('+12025550123').message(), throwsA(isA<PlatformException>()));
          });
          return;
        }

        for (final entry in <String?, String>{
          null: 'sms:+12025550123',
          '': 'sms:+12025550123',
          'Olá & + %20\n👋': 'sms:+12025550123?body=Ol%C3%A1%20%26%20%2B%20%2520%0A%F0%9F%91%8B',
        }.entries) {
          test('when composing with "${entry.key}", it should open the encoded SMS link', () async {
            final links = <Uri>[];
            final number = PhoneNumber.test(
              '+1 (202) 555-0123',
              launcher: (uri) async {
                links.add(uri);
                return true;
              },
            );
            await number.message(body: entry.key);
            expect(links.single.toString(), entry.value);
          });
        }
        test('when no handler accepts the link, it should return false', () async {
          final number = PhoneNumber.test('+12025550123', launcher: (_) async => false);
          expect(await number.message(), isFalse);
        });
      });
    }
  });

  group('PhoneNumber', () {
    group('when parsing a phone number', () {
      test(
        'when the number is formatted, it should accept the value',
        () {
          expect(
            PhoneNumber.parse('+1 (202) 555-0123').toDisplayString(),
            '+1 202-555-0123',
          );
        },
      );

      test(
        'when the number has no formatting, it should accept the value',
        () {
          expect(
            PhoneNumber.parse('+12025550123').toDisplayString(),
            '+1 202-555-0123',
          );
        },
      );

      test(
        'when the number has a possible length but an unallocated prefix, '
        'it should accept the value',
        () {
          expect(
            PhoneNumber.parse('+15556625497').toDisplayString(),
            '+1 555-662-5497',
          );
        },
      );

      test(
        'when the number is malformed, it should throw a FormatException',
        () {
          expect(
            () => PhoneNumber.parse('not a phone number'),
            throwsFormatException,
          );
        },
      );

      test(
        'when the country calling code is missing, '
        'it should throw a FormatException',
        () {
          expect(
            () => PhoneNumber.parse('12025550123'),
            throwsFormatException,
          );
        },
      );

      test(
        'when the country calling code is unknown, '
        'it should throw a FormatException',
        () {
          expect(
            () => PhoneNumber.parse('+999 123456789'),
            throwsFormatException,
          );
        },
      );

      test('when the number has only a local length, it should reject it', () {
        expect(
          () => PhoneNumber.parse('+1 5550123'),
          throwsFormatException,
        );
      });

      test(
        'when the number has an invalid length, '
        'it should throw a FormatException',
        () {
          expect(
            () => PhoneNumber.parse('+55 11 123'),
            throwsFormatException,
          );
        },
      );
    });

    group('when trying to parse a phone number', () {
      test('when the value is complete, it should return the number', () {
        expect(
          PhoneNumber.tryParse('+1 415 555 2671')?.e164,
          '+14155552671',
        );
      });

      test('when the leading plus is missing, it should return null', () {
        expect(PhoneNumber.tryParse('14155552671'), isNull);
      });

      test('when the length is impossible, it should return null', () {
        expect(PhoneNumber.tryParse('+1 415 555'), isNull);
      });
    });

    group('when checking whether the number is valid', () {
      test(
        'when the prefix is recognized, it should return true',
        () {
          expect(PhoneNumber.parse('+1 415 555 2671').isValid, isTrue);
        },
      );

      test(
        'when the prefix is unallocated, it should return false',
        () {
          expect(PhoneNumber.parse('+1 999 999 9999').isValid, isFalse);
        },
      );
    });

    group('when reading the E.164 value', () {
      test(
        'when the input contains formatting, '
        'it should return the canonical value',
        () {
          expect(
            PhoneNumber.parse('+1 (202) 555-0123').e164,
            '+12025550123',
          );
        },
      );

      test(
        'when the prefix is unallocated, '
        'it should return the canonical value',
        () {
          expect(
            PhoneNumber.parse('+15556625497').e164,
            '+15556625497',
          );
        },
      );
    });

    group('when producing display text', () {
      test(
        'when the country code is included, '
        'it should return an international display value',
        () {
          expect(
            PhoneNumber.parse('+1 202-555-0123').toDisplayString(),
            '+1 202-555-0123',
          );
        },
      );

      test(
        'when the country code is omitted, '
        'it should retain international grouping',
        () {
          expect(
            PhoneNumber.parse('+1 202-555-0123').toDisplayString(
              includeCountryCode: false,
            ),
            '202-555-0123',
          );
        },
      );

      final internationalCases = <String, String>{
        '+55 11 91234 5678': '+55 11 91234-5678',
        '+1 415 555 2671': '+1 415-555-2671',
        '+1 416 555 0123': '+1 416-555-0123',
        '+44 20 7946 0018': '+44 20 7946 0018',
        '+33 6 55 57 05 76': '+33 6 55 57 05 76',
        '+39 02 3661 8300': '+39 02 3661 8300',
        '+54 9 11 2345 6789': '+54 9 11 2345-6789',
        '+7 912 345 67 89': '+7 912 345-67-89',
        '+7 701 123 4567': '+7 701 123 4567',
        '+81 90 1234 5678': '+81 90-1234-5678',
        '+254 712 123456': '+254 712 123456',
      };

      for (final entry in internationalCases.entries) {
        final input = entry.key;
        final expected = entry.value;
        test(
          'when the input is $input, it should return $expected',
          () {
            expect(
              PhoneNumber.parse(input).toDisplayString(),
              expected,
            );
          },
        );
      }
    });

    group('when calling the phone number', () {
      test(
        'when the number contains formatting, '
        'it should launch its canonical international URI',
        () async {
          late Uri launchedUri;
          final phoneNumber = PhoneNumber.test(
            '+1 (202) 555-0123',
            launcher: (uri) async {
              launchedUri = uri;
              return true;
            },
          );

          await phoneNumber.call();

          expect(launchedUri.toString(), 'tel:+12025550123');
        },
      );

      test(
        'when the launcher accepts the URI, it should return true',
        () async {
          final phoneNumber = PhoneNumber.test(
            '+1 202-555-0123',
            launcher: (_) async => true,
          );

          expect(await phoneNumber.call(), isTrue);
        },
      );

      test(
        'when the launcher rejects the URI, it should return false',
        () async {
          final phoneNumber = PhoneNumber.test(
            '+1 202-555-0123',
            launcher: (_) async => false,
          );

          expect(await phoneNumber.call(), isFalse);
        },
      );
    });
  });
}
