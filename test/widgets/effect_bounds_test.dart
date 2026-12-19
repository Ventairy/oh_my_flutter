import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

part 'effect_bounds/aliased_blur_effect.dart';
part 'effect_bounds/aliased_motion_effect.dart';
part 'effect_bounds/aliased_scale_motion_effect.dart';
part 'effect_bounds/bounded_motion_effect.dart';
part 'effect_bounds/sampled_motion_effect.dart';
part 'effect_bounds/underdeclared_motion_effect.dart';

Widget _testApp(MotionEffect effect) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: Motion(
          effect: effect,
          child: const SizedBox(width: 40, height: 20),
        ),
      ),
    ),
  );
}

RenderBox _transitionRenderBox(WidgetTester tester) {
  return tester.renderObject<RenderBox>(
    find
        .descendant(
          of: find.byType(Motion),
          matching: find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == '_MotionTransition',
          ),
        )
        .first,
  );
}

void main() {
  group('EffectBounds', () {
    test('when created, it should expose neutral defaults', () {
      const bounds = EffectBounds();

      expect(
        (
          bounds.minimumOffset,
          bounds.maximumOffset,
          bounds.maximumScale,
          bounds.maximumRotationDegrees,
          bounds.maximumBlurSigma,
        ),
        (Offset.zero, Offset.zero, 1, 0, 0),
      );
    });

    test('when rotation bounds are negative, it should reject the configuration', () {
      expect(
        () => EffectBounds(maximumRotationDegrees: -1),
        throwsAssertionError,
      );
    });

    test('when maximum blur sigma is negative, it should reject the configuration', () {
      expect(() => EffectBounds(maximumBlurSigma: -1), throwsAssertionError);
    });

    testWidgets('when a custom effect declares a brief blur, it should reserve the halo', (tester) async {
      await tester.pumpWidget(_testApp(const MotionEffect.custom(_AliasedBlurEffect())));
      expect(_transitionRenderBox(tester).paintBounds, const Rect.fromLTRB(-12, -12, 52, 32));
    });

    test('when an effect omits bounds, it should expose null', () {
      const effect = MotionEffect.custom(_SampledMotionEffect());

      expect(effect.bounds, isNull);
    });

    testWidgets(
      'when a custom oscillating effect declares bounds, it should include unsampled peaks',
      (tester) async {
        await tester.pumpWidget(_testApp(const MotionEffect.custom(_AliasedMotionEffect())));

        expect(
          _transitionRenderBox(tester).paintBounds,
          const Rect.fromLTRB(-20, 0, 60, 20),
        );
      },
    );

    testWidgets(
      'when a custom scaling effect declares bounds, it should include unsampled growth',
      (tester) async {
        await tester.pumpWidget(
          _testApp(const MotionEffect.custom(_AliasedScaleMotionEffect())),
        );

        expect(
          _transitionRenderBox(tester).paintBounds,
          const Rect.fromLTRB(-20, -10, 60, 30),
        );
      },
    );

    testWidgets(
      'when sampling finds a larger extent, it should expand declared bounds',
      (tester) async {
        await tester.pumpWidget(
          _testApp(const MotionEffect.custom(_UnderdeclaredMotionEffect())),
        );

        expect(
          _transitionRenderBox(tester).paintBounds,
          const Rect.fromLTRB(-20, 0, 60, 20),
        );
      },
    );

    for (final (:description, :bounds) in <({String description, EffectBounds bounds})>[
      (
        description: 'minimum offset is not finite',
        bounds: const EffectBounds(
          minimumOffset: Offset(double.negativeInfinity, 0),
        ),
      ),
      (
        description: 'maximum offset is not finite',
        bounds: const EffectBounds(
          maximumOffset: Offset(0, double.nan),
        ),
      ),
      (
        description: 'minimum horizontal offset exceeds maximum',
        bounds: const EffectBounds(
          minimumOffset: Offset(2, 0),
          maximumOffset: Offset(1, 0),
        ),
      ),
      (
        description: 'minimum vertical offset exceeds maximum',
        bounds: const EffectBounds(
          minimumOffset: Offset(0, 2),
          maximumOffset: Offset(0, 1),
        ),
      ),
    ]) {
      testWidgets('when $description, it should reject mounting', (
        tester,
      ) async {
        await tester.pumpWidget(
          _testApp(MotionEffect.custom(_BoundedMotionEffect(bounds))),
        );

        expect(tester.takeException(), isA<AssertionError>());
      });
    }

    for (final (:description, :maximumScale) in <({String description, double maximumScale})>[
      (description: 'maximum scale is negative', maximumScale: -1),
      (description: 'maximum scale is not finite', maximumScale: double.infinity),
    ]) {
      test('when $description, it should reject construction', () {
        expect(
          () => EffectBounds(maximumScale: maximumScale),
          throwsA(isA<AssertionError>()),
        );
      });
    }
  });
}
