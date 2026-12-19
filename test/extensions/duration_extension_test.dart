import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  for (final (remaining, expected) in [
    (const Duration(days: 2, hours: 12), '2d'),
    (const Duration(hours: 23, minutes: 59, seconds: 59), '23h'),
    (const Duration(minutes: 90), '1h'),
    (const Duration(minutes: 59, seconds: 59, microseconds: 1), '1h'),
    (const Duration(minutes: 59, seconds: 59), '59m'),
    (const Duration(seconds: 60), '1m'),
    (const Duration(seconds: 59), '59s'),
    (const Duration(microseconds: 1), '1s'),
    (Duration.zero, 'ready'),
    (const Duration(seconds: -1), 'ready'),
  ]) {
    test('when $remaining remains, it should format as $expected', () {
      expect(
        remaining.timeRemaining(
          onDays: (n) => '${n}d',
          onHours: (n) => '${n}h',
          onMinutes: (n) => '${n}m',
          onSeconds: (n) => '${n}s',
          onZero: () => 'ready',
        ),
        expected,
      );
    });
  }

  test('when hours and days are omitted, it should return total minutes', () {
    expect(const Duration(days: 1, minutes: 90).timeRemaining(onMinutes: (n) => n, onSeconds: (n) => -1), 1530);
  });

  test('when only seconds are supplied, it should round total seconds up', () {
    expect(const Duration(minutes: 2, milliseconds: 1).timeRemaining(onSeconds: (n) => n), 121);
  });

  test('when onZero is omitted, it should clamp a negative duration to zero seconds', () {
    expect(const Duration(seconds: -3).timeRemaining(onSeconds: (n) => n), 0);
  });
}
