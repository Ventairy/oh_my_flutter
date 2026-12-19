import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when constructing continuous effects, it should expose independent default timings', () {
    const effects = <ContinuousMotionEffect>[.shake(offset: Offset(1, 0)), .rotate(), .floating(), .pulseFade()];
    expect(
      [for (final effect in effects) (effect.attack.inMilliseconds, effect.release.inMilliseconds)],
      [(50, 250), (200, 300), (0, 300), (0, 200)],
    );
  });

  test('when shake frequency is zero, it should reject the configuration', () {
    expect(() => ContinuousMotionEffect.shake(offset: .zero, frequency: 0), throwsAssertionError);
  });

  test('when rotation speed is infinite, it should reject the configuration', () {
    expect(() => ContinuousMotionEffect.rotate(degreesPerSecond: double.infinity), throwsAssertionError);
  });

  for (final entry in <String, ContinuousMotionEffect>{
    'period': const .floating(period: .zero),
    'attack': const .rotate(attack: Duration(milliseconds: -1)),
    'release': const .pulseFade(release: Duration(milliseconds: -1)),
    'delay': const .floating(delay: Duration(milliseconds: -1)),
  }.entries) {
    testWidgets('when the ${entry.key} is invalid, it should reject the configuration', (tester) async {
      await tester.pumpWidget(Motion.continuous(effect: entry.value, child: const SizedBox()));
      expect(tester.takeException(), isA<AssertionError>());
    });
  }
}
