import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

part 'text_motion/blur_reveal.dart';
part 'text_motion/probe_motion_effect.dart';
part 'text_motion/quantized_glyph_reveal.dart';

Widget _testApp({
  required Widget child,
  bool disableAnimations = false,
  bool reduceMotion = false,
  bool tickersEnabled = true,
}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations, reduceMotion: reduceMotion),
      child: TickerMode(
        enabled: tickersEnabled,
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

List<double> _fadeValues(WidgetTester tester) {
  return List<double>.of(
    _debugProperty<Iterable<double>>(tester, 'characterOpacities'),
  );
}

Finder _optimizedTextMotion() {
  return find.descendant(
    of: find.byType(TextMotion),
    matching: find.byWidgetPredicate(
      (widget) => widget.runtimeType.toString() == '_OptimizedTextMotion',
    ),
  );
}

T _debugProperty<T>(WidgetTester tester, String name) {
  final renderObject = tester.renderObject<RenderObject>(
    _optimizedTextMotion(),
  );
  final property = renderObject.toDiagnosticsNode().getProperties().singleWhere((property) => property.name == name);
  final value = (property as DiagnosticsProperty<T>).value;
  if (value == null) {
    throw StateError('TextMotion diagnostic $name is null.');
  }
  return value;
}

List<double> _probeValues(WidgetTester tester) {
  return _debugProperty<Iterable<Offset>>(
    tester,
    'characterTranslations',
  ).map((translation) => translation.dx).toList(growable: false);
}

void main() {
  for (final settings in [
    (label: 'disabled animations', disableAnimations: true, reduceMotion: false),
    (label: 'reduced motion', disableAnimations: false, reduceMotion: true),
    (label: 'both motion preferences', disableAnimations: true, reduceMotion: true),
  ]) {
    testWidgets('when the platform requests ${settings.label}, it should reveal every character immediately', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testApp(
          disableAnimations: settings.disableAnimations,
          reduceMotion: settings.reduceMotion,
          child: const TextMotion(
            effect: .fadeIn(delay: Duration(seconds: 1)),
            child: Text('AB'),
          ),
        ),
      );

      expect((_fadeValues(tester).join(','), tester.hasRunningAnimations), ('1.0,1.0', false));
    });
  }

  group('TextMotion startup', () {
    test('when omitted, it should default every constructor to play', () {
      expect(
        (
          const TextMotion(
            effect: .fadeIn(),
            child: Text('A'),
          ).startup,
          const TextMotion.list(
            effects: <MotionEffect>[MotionEffect.fadeIn()],
            child: Text('A'),
          ).startup,
        ),
        (MotionStartup.play, MotionStartup.play),
      );
    });

    testWidgets(
      'when startup holds, it should show every grapheme at the start',
      (tester) async {
        final events = <String>[];
        await tester.pumpWidget(
          _testApp(
            child: TextMotion(
              startup: MotionStartup.hold,
              effect: .fadeIn(
                onStart: () => events.add('start'),
                onEnd: () => events.add('end'),
              ),
              child: const Text('AB'),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));

        expect(
          (
            _fadeValues(tester).join(','),
            events.join(','),
            tester.binding.transientCallbackCount,
          ),
          ('0.0,0.0', '', 0),
        );
      },
    );

    testWidgets(
      'when startup skips, it should show every grapheme at the end',
      (tester) async {
        final events = <String>[];
        await tester.pumpWidget(
          _testApp(
            child: TextMotion(
              startup: MotionStartup.skip,
              effect: .fadeIn(
                onStart: () => events.add('start'),
                onEnd: () => events.add('end'),
              ),
              child: const Text('AB'),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));

        expect(
          (
            _fadeValues(tester).join(','),
            events.join(','),
            tester.binding.transientCallbackCount,
          ),
          ('1.0,1.0', '', 0),
        );
      },
    );

    testWidgets(
      'when listed startup skips, it should end every grapheme effect',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion.list(
              startup: MotionStartup.skip,
              effects: <MotionEffect>[
                MotionEffect.fadeIn(),
                MotionEffect.scaleIn(scale: 0.4),
              ],
              child: Text('AB'),
            ),
          ),
        );

        expect(
          (
            _fadeValues(tester).join(','),
            _debugProperty<Iterable<double>>(
              tester,
              'characterScales',
            ).join(','),
          ),
          ('1.0,1.0', '1.0,1.0'),
        );
      },
    );

    testWidgets(
      'when listed startup holds, it should start every grapheme effect',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion.list(
              startup: MotionStartup.hold,
              effects: <MotionEffect>[
                MotionEffect.fadeIn(),
                MotionEffect.scaleIn(scale: 0.4),
              ],
              child: Text('AB'),
            ),
          ),
        );

        expect(
          (
            _fadeValues(tester).join(','),
            _debugProperty<Iterable<double>>(
              tester,
              'characterScales',
            ).join(','),
          ),
          ('0.0,0.0', '0.4,0.4'),
        );
      },
    );

    testWidgets(
      'when skipped text is played, it should restart with its stagger',
      (tester) async {
        final controller = MotionController();
        await tester.pumpWidget(
          _testApp(
            child: TextMotion(
              controller: controller,
              startup: MotionStartup.skip,
              effect: const .fadeIn(
                duration: Duration(milliseconds: 100),
              ),
              stagger: const Duration(milliseconds: 50),
              child: const Text('AB'),
            ),
          ),
        );
        final skipped = _fadeValues(tester).join(',');
        controller.play();
        await tester.pump();
        final restarted = _fadeValues(tester).join(',');
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          (skipped, restarted, _fadeValues(tester).join(',')),
          ('1.0,1.0', '0.0,0.0', '0.5,0.0'),
        );
      },
    );

    testWidgets(
      'when reduced motion is enabled, it should preserve skipped startup',
      (tester) async {
        final events = <String>[];
        await tester.pumpWidget(
          _testApp(
            disableAnimations: true,
            child: TextMotion(
              startup: MotionStartup.skip,
              effect: .fadeIn(
                onStart: () => events.add('start'),
                onEnd: () => events.add('end'),
              ),
              child: const Text('AB'),
            ),
          ),
        );

        expect(
          (_fadeValues(tester).join(','), events.join(',')),
          ('1.0,1.0', ''),
        );
      },
    );
  });

  group('TextMotion', () {
    testWidgets(
      'when built, it should own rendering without delegating through Motion',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .move(
                begin: Offset(0, 8),
                end: Offset.zero,
              ),
              child: Text('Text'),
            ),
          ),
        );

        expect(
          find.descendant(
            of: find.byType(TextMotion),
            matching: find.byType(Motion),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'when text contains multiple letters, it should stagger one effect across them',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(
                duration: Duration(milliseconds: 100),
              ),
              stagger: Duration(milliseconds: 50),
              child: Text('AB'),
            ),
          ),
        );
        final start = _fadeValues(tester);
        await tester.pump(const Duration(milliseconds: 50));
        final afterFirstStagger = _fadeValues(tester);
        await tester.pump(const Duration(milliseconds: 50));
        final afterOneEffectDuration = _fadeValues(tester);
        await tester.pump(const Duration(milliseconds: 50));
        final end = _fadeValues(tester);

        expect(
          listEquals(start, <double>[0, 0]) &&
              listEquals(afterFirstStagger, <double>[0.5, 0]) &&
              listEquals(afterOneEffectDuration, <double>[1, 0.5]) &&
              listEquals(end, <double>[1, 1]),
          isTrue,
        );
      },
    );

    testWidgets(
      'when text contains extended graphemes, it should keep each grapheme together',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(),
              child: Text(
                'Aé👨‍👩‍👧‍👦'
                '🇧🇷',
              ),
            ),
          ),
        );

        expect(
          _debugProperty<int>(tester, 'animatedCharacterCount'),
          4,
        );
      },
    );

    testWidgets(
      'when text contains whitespace, it should animate only visible graphemes',
      (tester) async {
        const textKey = Key('text_with_whitespace');
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(),
              child: Text('A B\nC', key: textKey),
            ),
          ),
        );
        expect(
          (
            _debugProperty<int>(tester, 'animatedCharacterCount'),
            _debugProperty<Iterable<String>>(
              tester,
              'graphemes',
            ).join(),
          ),
          (3, 'A B\nC'),
        );
      },
    );

    testWidgets(
      'when soft hyphens are hidden, it should preserve the source paragraph width',
      (tester) async {
        const sourceKey = Key('hidden-hyphen-source');
        const motionKey = Key('hidden-hyphen-motion');
        await tester.pumpWidget(
          _testApp(
            child: const SizedBox(
              width: 70,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ABC\u00ADDEF',
                    key: sourceKey,
                    style: TextStyle(fontSize: 20),
                    textWidthBasis: TextWidthBasis.longestLine,
                    hyphens: Hyphens.hidden,
                  ),
                  TextMotion(
                    startup: MotionStartup.skip,
                    effect: .fadeIn(),
                    child: Text(
                      'ABC\u00ADDEF',
                      key: motionKey,
                      style: TextStyle(fontSize: 20),
                      textWidthBasis: TextWidthBasis.longestLine,
                      hyphens: Hyphens.hidden,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(tester.getSize(find.byKey(motionKey)).width, tester.getSize(find.byKey(sourceKey)).width);
      },
    );

    testWidgets(
      'when soft hyphens use the default policy, it should paint the inserted paragraph glyphs',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const SizedBox(
              width: 70,
              child: TextMotion(
                startup: MotionStartup.skip,
                effect: .fadeIn(),
                child: Text('ABC\u00ADDEF', style: TextStyle(fontSize: 20)),
              ),
            ),
          ),
        );

        expect(_optimizedTextMotion(), paintsExactlyCountTimes(#drawParagraph, 1));
      },
    );

    testWidgets(
      'when soft hyphens become hidden, it should refresh the paragraph layout',
      (tester) async {
        const sourceKey = Key('updated-hyphen-source');
        const motionKey = Key('updated-hyphen-motion');
        var hyphens = Hyphens.manual;
        late StateSetter update;
        await tester.pumpWidget(
          _testApp(
            child: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return SizedBox(
                  width: 70,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ABC\u00ADDEF',
                        key: sourceKey,
                        style: const TextStyle(fontSize: 20),
                        textWidthBasis: TextWidthBasis.longestLine,
                        hyphens: hyphens,
                      ),
                      TextMotion(
                        startup: MotionStartup.skip,
                        effect: const .fadeIn(),
                        child: Text(
                          'ABC\u00ADDEF',
                          key: motionKey,
                          style: const TextStyle(fontSize: 20),
                          textWidthBasis: TextWidthBasis.longestLine,
                          hyphens: hyphens,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        update(() => hyphens = Hyphens.hidden);
        await tester.pump();

        expect(tester.getSize(find.byKey(motionKey)).width, tester.getSize(find.byKey(sourceKey)).width);
      },
    );

    testWidgets(
      'when text contains invisible break controls, it should keep them in the paragraph',
      (tester) async {
        const textKey = Key('text_with_break_controls');
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(),
              child: Text('A\u200BB\u00ADC', key: textKey),
            ),
          ),
        );
        expect(
          (
            _debugProperty<int>(tester, 'animatedCharacterCount'),
            _debugProperty<Iterable<String>>(
              tester,
              'graphemes',
            ).join(),
          ),
          (3, 'A\u200BB\u00ADC'),
        );
      },
    );

    testWidgets(
      'when text has no visible graphemes, it should schedule no motion work',
      (tester) async {
        const textKey = Key('whitespace_only_text');
        final controller = MotionController();
        await tester.pumpWidget(
          _testApp(
            child: TextMotion(
              controller: controller,
              effect: const .shake(
                offset: Offset(0, 8),
                count: 2,
                damping: 0,
                playback: .loop,
                duration: Duration(milliseconds: 2400),
              ),
              child: const Text(' \n\u200B', key: textKey),
            ),
          ),
        );
        controller.play();
        await tester.pump();

        expect(
          tester.binding.transientCallbackCount == 0 &&
              _optimizedTextMotion().evaluate().isEmpty &&
              find.byKey(textKey).evaluate().length == 1,
          isTrue,
        );
      },
    );

    testWidgets(
      'when controlled one-shot text finishes, it should replay every grapheme from the start',
      (tester) async {
        final controller = MotionController();
        await tester.pumpWidget(
          _testApp(
            child: TextMotion(
              controller: controller,
              effect: const .fadeIn(
                duration: Duration(milliseconds: 100),
              ),
              stagger: const Duration(milliseconds: 50),
              child: const Text('AB'),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 150));

        controller.play();
        await tester.pump();

        expect(_fadeValues(tester), <double>[0, 0]);
      },
    );

    testWidgets(
      'when controlled effects are listed, it should preserve their independent delays',
      (tester) async {
        final controller = MotionController();
        final events = <String>[];
        await tester.pumpWidget(
          _testApp(
            child: TextMotion.list(
              controller: controller,
              effects: [
                MotionEffect.fadeIn(
                  duration: const Duration(milliseconds: 100),
                  onStart: () => events.add('first'),
                ),
                MotionEffect.scaleIn(
                  duration: const Duration(milliseconds: 100),
                  delay: const Duration(milliseconds: 50),
                  onStart: () => events.add('second'),
                ),
              ],
              stagger: const Duration(milliseconds: 25),
              child: const Text('AB'),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 175));
        events.clear();

        controller.play();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 49));
        await tester.pump(const Duration(milliseconds: 1));

        expect(events, <String>['first', 'second']);
      },
    );

    testWidgets(
      'when shared with Motion, it should replay both attached widgets',
      (tester) async {
        final controller = MotionController();
        final events = <String>[];
        await tester.pumpWidget(
          _testApp(
            child: Row(
              children: [
                Motion(
                  controller: controller,
                  effect: .fadeIn(
                    duration: const Duration(milliseconds: 100),
                    onStart: () => events.add('motion'),
                  ),
                  child: const SizedBox(width: 20, height: 20),
                ),
                TextMotion(
                  controller: controller,
                  effect: .fadeIn(
                    duration: const Duration(milliseconds: 100),
                    onStart: () => events.add('text'),
                  ),
                  child: const Text('AB'),
                ),
              ],
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 130));
        events.clear();

        controller.play();
        await tester.pump();

        expect(events, <String>['motion', 'text']);
      },
    );

    testWidgets(
      'when animations are disabled, it should replay its lifecycle at the endpoint',
      (tester) async {
        final controller = MotionController();
        final events = <String>[];
        await tester.pumpWidget(
          _testApp(
            disableAnimations: true,
            child: TextMotion(
              controller: controller,
              effect: .fadeIn(
                onStart: () => events.add('start'),
                onEnd: () => events.add('end'),
              ),
              child: const Text('AB'),
            ),
          ),
        );
        events.clear();

        controller.play();
        await tester.pump();

        expect(
          (events.join(','), _fadeValues(tester).join(',')),
          ('start,end', '1.0,1.0'),
        );
      },
    );

    testWidgets(
      'when controlled looping text is playing, it should restart every grapheme phase',
      (tester) async {
        final controller = MotionController();
        await tester.pumpWidget(
          _testApp(
            child: TextMotion(
              controller: controller,
              effect: const .custom(
                _ProbeMotionEffect(
                  duration: Duration(milliseconds: 100),
                ),
              ),
              stagger: const Duration(milliseconds: 25),
              child: const Text('AB'),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 25));

        controller.play();
        await tester.pump();

        expect(_probeValues(tester), <double>[0, 0.75]);
      },
    );

    testWidgets(
      'when effects are listed, it should apply every effect to every letter',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion.list(
              effects: [
                MotionEffect.fadeIn(),
                MotionEffect.move(
                  begin: Offset(0, 8),
                  end: Offset.zero,
                ),
              ],
              child: Text('AB'),
            ),
          ),
        );
        expect(
          listEquals(
                _debugProperty<Iterable<String>>(
                  tester,
                  'effects',
                ).toList(),
                <String>[
                  const MotionEffect.fadeIn().runtimeType.toString(),
                  const MotionEffect.move(begin: .zero, end: .zero).runtimeType.toString(),
                ],
              ) &&
              _debugProperty<int>(tester, 'animatedCharacterCount') == 2 &&
              _debugProperty<bool>(tester, 'usesAtlas'),
          isTrue,
        );
      },
    );

    testWidgets(
      'when built-in transforms are listed, it should preserve declaration order',
      (tester) async {
        const move = MotionEffect.move(
          begin: Offset(10, 0),
          end: Offset.zero,
        );
        const scale = MotionEffect.scaleIn(scale: 0.5);
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion.list(
              effects: [move, scale],
              child: Text('A'),
            ),
          ),
        );
        final moveThenScale = _debugProperty<Iterable<Offset>>(
          tester,
          'characterTranslations',
        ).single;
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion.list(
              effects: [scale, move],
              child: Text('A'),
            ),
          ),
        );
        final scaleThenMove = _debugProperty<Iterable<Offset>>(
          tester,
          'characterTranslations',
        ).single;

        expect(
          (moveThenScale.dx - 5).abs() < 0.01 && (scaleThenMove.dx - 10).abs() < 0.01,
          isTrue,
        );
      },
    );

    testWidgets(
      'when one effect animates many letters, it should use one scheduler entry',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .shake(
                offset: Offset(0, 8),
                count: 2,
                damping: 0,
                playback: .loop,
                duration: Duration(milliseconds: 2400),
              ),
              child: Text('Shared scheduler'),
            ),
          ),
        );

        expect(tester.binding.transientCallbackCount, 1);
      },
    );

    testWidgets(
      'when looping with stagger, it should preserve the effect period and offset letter phases',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .custom(
                _ProbeMotionEffect(
                  duration: Duration(milliseconds: 100),
                ),
              ),
              stagger: Duration(milliseconds: 25),
              child: Text('AB'),
            ),
          ),
        );
        final start = _probeValues(tester);
        await tester.pump(const Duration(milliseconds: 25));
        final quarterCycle = _probeValues(tester);
        await tester.pump(const Duration(milliseconds: 75));
        final completeCycle = _probeValues(tester);

        expect(
          (start[0] - 0).abs() < 0.01 &&
              (start[1] - 0.75).abs() < 0.01 &&
              (quarterCycle[0] - 0.25).abs() < 0.01 &&
              (quarterCycle[1] - 0).abs() < 0.01 &&
              (completeCycle[0] - 0).abs() < 0.01 &&
              (completeCycle[1] - 0.75).abs() < 0.01 &&
              tester.hasRunningAnimations,
          isTrue,
        );
      },
    );

    testWidgets(
      'when one-shot playback finishes, it should call lifecycle callbacks once',
      (tester) async {
        final events = <String>[];
        await tester.pumpWidget(
          _testApp(
            child: TextMotion(
              effect: .fadeIn(
                duration: const Duration(milliseconds: 100),
                onStart: () => events.add('start'),
                onEnd: () => events.add('end'),
              ),
              stagger: const Duration(milliseconds: 50),
              child: const Text('AB'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        await tester.pump();

        expect(events, <String>['start', 'end']);
      },
    );

    testWidgets(
      'when animations are disabled, it should show every letter at the endpoint',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            disableAnimations: true,
            child: const TextMotion(
              effect: .fadeIn(),
              stagger: Duration(milliseconds: 50),
              child: Text('ABC'),
            ),
          ),
        );

        expect(
          listEquals(_fadeValues(tester), <double>[1, 1, 1]) && tester.binding.transientCallbackCount == 0,
          isTrue,
        );
      },
    );

    testWidgets(
      'when the source text is configured, it should preserve its public presentation values',
      (tester) async {
        const textKey = Key('source_text');
        const style = TextStyle(fontSize: 24, letterSpacing: 2);
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(),
              child: Text(
                'AB',
                key: textKey,
                style: style,
                textAlign: TextAlign.end,
                textDirection: TextDirection.rtl,
                locale: Locale('pt', 'BR'),
                softWrap: false,
                overflow: TextOverflow.fade,
                textScaler: TextScaler.linear(1.2),
                maxLines: 1,
                semanticsLabel: 'Letters A and B',
                semanticsIdentifier: 'animated_letters',
                textWidthBasis: TextWidthBasis.longestLine,
                selectionColor: Colors.purple,
              ),
            ),
          ),
        );
        expect(
          (
            _debugProperty<TextStyle>(tester, 'style').fontSize,
            _debugProperty<TextStyle>(tester, 'style').letterSpacing,
            _debugProperty<TextAlign>(tester, 'textAlign'),
            _debugProperty<TextDirection>(tester, 'textDirection'),
            _debugProperty<Locale>(tester, 'locale'),
            _debugProperty<bool>(tester, 'softWrap'),
            _debugProperty<TextOverflow>(tester, 'overflow'),
            _debugProperty<TextScaler>(tester, 'textScaler'),
            _debugProperty<int>(tester, 'maxLines'),
            _debugProperty<TextWidthBasis>(tester, 'textWidthBasis'),
          ),
          (
            style.fontSize,
            style.letterSpacing,
            TextAlign.end,
            TextDirection.rtl,
            const Locale('pt', 'BR'),
            false,
            TextOverflow.fade,
            const TextScaler.linear(1.2),
            1,
            TextWidthBasis.longestLine,
          ),
        );
      },
    );

    testWidgets(
      'when the source uses an ideographic baseline, it should align letter placeholders to it',
      (tester) async {
        const textKey = Key('ideographic_text');
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(),
              child: Text(
                '文',
                key: textKey,
                style: TextStyle(textBaseline: TextBaseline.ideographic),
              ),
            ),
          ),
        );
        expect(
          _debugProperty<TextBaseline>(tester, 'baseline'),
          TextBaseline.ideographic,
        );
      },
    );

    testWidgets(
      'when text scaling is configured, it should apply the scale once',
      (tester) async {
        const unscaledKey = Key('unscaled_text');
        const motionKey = Key('motion_text');
        await tester.pumpWidget(
          _testApp(
            disableAnimations: true,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextMotion(
                  effect: .fadeIn(),
                  child: Text(
                    'A',
                    key: unscaledKey,
                    style: TextStyle(fontSize: 20),
                    textScaler: TextScaler.noScaling,
                  ),
                ),
                TextMotion(
                  effect: .fadeIn(),
                  child: Text(
                    'A',
                    key: motionKey,
                    style: TextStyle(fontSize: 20),
                    textScaler: TextScaler.linear(2),
                  ),
                ),
              ],
            ),
          ),
        );
        final unscaledSize = tester.getSize(find.byKey(unscaledKey));
        final scaledSize = tester.getSize(find.byKey(motionKey));

        expect(
          (scaledSize.width / unscaledSize.width - 2).abs() < 0.05 &&
              (scaledSize.height / unscaledSize.height - 2).abs() < 0.05,
          isTrue,
          reason: 'unscaled: $unscaledSize, scaled: $scaledSize',
        );
      },
    );

    testWidgets(
      'when legacy text scaling is configured, it should preserve the scale',
      (tester) async {
        const unscaledKey = Key('legacy_unscaled_text');
        const scaledKey = Key('legacy_scaled_text');
        await tester.pumpWidget(
          _testApp(
            disableAnimations: true,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextMotion(
                  effect: .fadeIn(),
                  child: Text(
                    'A',
                    key: unscaledKey,
                    style: TextStyle(fontSize: 20),
                    textScaler: TextScaler.noScaling,
                  ),
                ),
                TextMotion(
                  effect: .fadeIn(),
                  child: Text(
                    'A',
                    key: scaledKey,
                    style: TextStyle(fontSize: 20),
                    // Regression coverage for Flutter's supported legacy API.
                    // ignore: deprecated_member_use
                    textScaleFactor: 2,
                  ),
                ),
              ],
            ),
          ),
        );
        final unscaledSize = tester.getSize(find.byKey(unscaledKey));
        final scaledSize = tester.getSize(find.byKey(scaledKey));

        expect(
          (scaledSize.width / unscaledSize.width - 2).abs() < 0.05 &&
              (scaledSize.height / unscaledSize.height - 2).abs() < 0.05,
          isTrue,
          reason: 'unscaled: $unscaledSize, scaled: $scaledSize',
        );
      },
    );

    testWidgets(
      'when text is scaled, it should keep move distances in logical pixels',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .move(
                begin: Offset(0, 8),
                end: Offset.zero,
                duration: Duration(milliseconds: 100),
              ),
              child: Text(
                'A',
                style: TextStyle(fontSize: 20),
                textScaler: TextScaler.linear(2),
              ),
            ),
          ),
        );
        final start = _debugProperty<Iterable<Offset>>(
          tester,
          'characterTranslations',
        ).single;
        await tester.pump(const Duration(milliseconds: 100));
        final end = _debugProperty<Iterable<Offset>>(
          tester,
          'characterTranslations',
        ).single;

        expect(
          (start.dy - 8).abs() < 0.01 && end.dy.abs() < 0.01,
          isTrue,
        );
      },
    );

    testWidgets(
      'when built-in effects animate many letters, it should use one compact render path',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion.list(
              effects: [
                MotionEffect.fadeIn(),
                MotionEffect.move(begin: Offset(0, 8), end: Offset.zero),
                MotionEffect.scaleIn(scale: 0.8),
                MotionEffect.shake(
                  offset: Offset(0, 8),
                  count: 2,
                  damping: 0,
                  playback: .loop,
                  duration: Duration(milliseconds: 2400),
                ),
              ],
              child: Text('Galaxy J5 performance path'),
            ),
          ),
        );
        final descendants = find
            .descendant(
              of: find.byType(TextMotion),
              matching: find.byWidgetPredicate((widget) => true),
            )
            .evaluate()
            .length;

        expect(
          _optimizedTextMotion().evaluate().length == 1 &&
              descendants < 10 &&
              _debugProperty<bool>(tester, 'usesAtlas'),
          isTrue,
        );
      },
    );

    testWidgets(
      'when blurred text waits fully hidden, it should prepare the glyph atlas when playback starts',
      (tester) async {
        final controller = MotionController();
        await tester.pumpWidget(
          _testApp(
            child: TextMotion(
              controller: controller,
              startup: MotionStartup.hold,
              effect: const .custom(_BlurReveal()),
              child: const Text('Soft edges in motion'),
            ),
          ),
        );
        final atlasWhileHidden = _debugProperty<bool>(tester, 'usesAtlas');

        controller.play();

        expect((atlasWhileHidden, _debugProperty<bool>(tester, 'usesAtlas')), (false, true));
      },
    );

    testWidgets(
      'when clipped text grows beyond the atlas limit, it should atlas the glyphs again after narrowing',
      (tester) async {
        tester.view
          ..devicePixelRatio = 3
          ..physicalSize = const Size(4080, 480);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final width = ValueNotifier<double>(300);
        addTearDown(width.dispose);
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: ValueListenableBuilder(
                valueListenable: width,
                builder: (context, value, child) => SizedBox(width: value, child: child),
                child: const TextMotion(
                  startup: MotionStartup.hold,
                  effect: .shake(
                    offset: Offset(0, 8),
                    count: 2,
                    damping: 0,
                    playback: .loop,
                    duration: Duration(milliseconds: 2400),
                  ),
                  child: Text(
                    'ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789',
                    style: TextStyle(fontSize: 90),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        );
        final narrow = _debugProperty<bool>(tester, 'usesAtlas');
        width.value = 480;
        await tester.pump();
        final wider = _debugProperty<bool>(tester, 'usesAtlas');
        width.value = 1300;
        await tester.pump();
        final oversized = _debugProperty<bool>(tester, 'usesAtlas');
        width.value = 300;
        await tester.pump();

        expect((narrow, wider, oversized, _debugProperty<bool>(tester, 'usesAtlas')), (true, true, false, true));
      },
    );

    testWidgets(
      'when staggered glyph opacity rounds to zero, it should omit the transparent atlas edges',
      (tester) async {
        final controller = MotionController();
        await tester.pumpWidget(
          _testApp(
            child: TextMotion(
              controller: controller,
              startup: MotionStartup.hold,
              effect: const .custom(_QuantizedGlyphReveal()),
              stagger: const Duration(milliseconds: 80),
              child: const Text('ABCD'),
            ),
          ),
        );
        List<int> submittedGlyphCounts() {
          final render = tester.renderObject<RenderObject>(_optimizedTextMotion());
          final canvas = TestRecordingCanvas();
          render.paint(TestRecordingPaintingContext(canvas), Offset.zero);
          return [
            for (final record in canvas.invocations)
              if (record.invocation.memberName == #drawRawAtlas)
                (record.invocation.positionalArguments[2] as List<double>).length ~/ 4,
          ];
        }

        final held = submittedGlyphCounts();
        controller.play();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 110));

        expect(
          [held, submittedGlyphCounts()],
          [
            <int>[],
            [2],
          ],
        );
      },
    );

    testWidgets(
      'when plain text uses the atlas, it should skip the empty paragraph draw',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .shake(
                offset: Offset(0, 8),
                count: 2,
                damping: 0,
                playback: .loop,
                duration: Duration(milliseconds: 2400),
              ),
              child: Text('Galaxy J5 performance path'),
            ),
          ),
        );

        expect(_debugProperty<bool>(tester, 'paintsParagraph'), isFalse);
      },
    );

    testWidgets(
      'when decoration spans whitespace, it should retain the paragraph draw',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .shake(
                offset: Offset(0, 8),
                count: 2,
                damping: 0,
                playback: .loop,
                duration: Duration(milliseconds: 2400),
              ),
              child: Text(
                'A A',
                style: TextStyle(decoration: TextDecoration.underline),
              ),
            ),
          ),
        );

        expect(_debugProperty<bool>(tester, 'paintsParagraph'), isTrue);
      },
    );

    testWidgets(
      'when text is ellipsized, it should retain the paragraph draw',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const SizedBox(
              width: 24,
              child: TextMotion(
                effect: .shake(
                  offset: Offset(0, 8),
                  count: 2,
                  damping: 0,
                  playback: .loop,
                  duration: Duration(milliseconds: 2400),
                ),
                child: Text(
                  'Overflowing text',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        );

        expect(_debugProperty<bool>(tester, 'paintsParagraph'), isTrue);
      },
    );

    testWidgets(
      'when a built-in curve overshoots, it should include the peak in its paint bounds',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .move(
                begin: Offset.zero,
                end: Offset(100, 0),
                curve: _PeakCurve(),
              ),
              child: Text('A'),
            ),
          ),
        );
        final renderObject = tester.renderObject<RenderBox>(
          _optimizedTextMotion(),
        );

        expect(
          renderObject.paintBounds.right >= renderObject.size.width + 199.9,
          isTrue,
        );
      },
    );

    testWidgets(
      'when no semantics label is supplied, it should expose the complete text once',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(),
              child: Text(
                'Hello',
                locale: Locale('en', 'US'),
                semanticsIdentifier: 'greeting',
              ),
            ),
          ),
        );
        final completeText = find.bySemanticsLabel('Hello');
        final node = tester.getSemantics(completeText);
        final localeAttribute = node.attributedLabel.attributes.single as LocaleStringAttribute;
        final result = (
          completeText.evaluate().length,
          find.bySemanticsLabel(RegExp(r'^H$')).evaluate().length,
          find.bySemanticsLabel(RegExp(r'^e$')).evaluate().length,
          find.bySemanticsLabel(RegExp(r'^l$')).evaluate().length,
          find.bySemanticsLabel(RegExp(r'^o$')).evaluate().length,
          node.identifier,
          localeAttribute.locale.toLanguageTag(),
        );
        semantics.dispose();

        expect(result, (1, 0, 0, 0, 0, 'greeting', 'en-US'));
      },
    );

    testWidgets(
      'when a semantics label is supplied, it should replace the visible text for accessibility',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(),
              child: Text(
                'OMF',
                semanticsLabel: 'Oh My Flutter',
              ),
            ),
          ),
        );
        final result = (
          find.bySemanticsLabel('Oh My Flutter').evaluate().length,
          find.bySemanticsLabel('OMF').evaluate().length,
        );
        semantics.dispose();

        expect(result, (1, 0));
      },
    );

    testWidgets(
      'when stagger is negative, it should reject mounting',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(),
              stagger: Duration(milliseconds: -1),
              child: Text('AB'),
            ),
          ),
        );

        expect(tester.takeException(), isA<AssertionError>());
      },
    );

    testWidgets(
      'when effects are empty, it should reject mounting',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion.list(
              effects: <MotionEffect>[],
              child: Text('AB'),
            ),
          ),
        );

        expect(tester.takeException(), isA<AssertionError>());
      },
    );

    testWidgets(
      'when the source effect duration is zero, it should reject mounting',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(duration: Duration.zero),
              stagger: Duration(milliseconds: 100),
              child: Text('AB'),
            ),
          ),
        );

        expect(tester.takeException(), isA<AssertionError>());
      },
    );

    testWidgets(
      'when the source uses rich text, it should reject mounting',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            child: const TextMotion(
              effect: .fadeIn(),
              child: Text.rich(TextSpan(text: 'AB')),
            ),
          ),
        );

        expect(tester.takeException(), isA<AssertionError>());
      },
    );
  });
}

class _PeakCurve extends Curve {
  const new();

  @override
  double transformInternal(double t) {
    return t <= 0.5 ? t * 4 : (1 - t) * 4;
  }
}
