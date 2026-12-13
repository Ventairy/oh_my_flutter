import 'package:alchemist/alchemist.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

Future<void> main() async {
  final config = AlchemistConfig.current();
  // Text masking bypasses retained blur layers. This scene has no text.
  await AlchemistConfig.runWithConfig(
    config: config.copyWith(ciGoldensConfig: config.ciGoldensConfig.copyWith(obscureText: false)),
    run: () async {
      for (final elapsed in [0, 150, 350]) {
        late ValueNotifier<bool> changed;
        await goldenTest(
          'when a scale blur swap reaches ${elapsed}ms, it should paint the expected frame',
          fileName: 'swap_scale_blur_${elapsed}ms',
          constraints: const BoxConstraints.tightFor(width: 120, height: 96),
          builder: () {
            changed = ValueNotifier(false);
            addTearDown(changed.dispose);
            return ColoredBox(
              color: const Color(0xFFFFFFFF),
              child: Center(
                child: ValueListenableBuilder<bool>(
                  valueListenable: changed,
                  builder: (context, value, child) => Swap(
                    effect: const ScaleBlurSwapEffect(scale: 0.8, blur: 6),
                    child: DecoratedBox(
                      key: ValueKey(value),
                      decoration: BoxDecoration(
                        color: value ? const Color(0xFF3557D4) : const Color(0xFFF17B34),
                        shape: value ? BoxShape.circle : BoxShape.rectangle,
                      ),
                      child: const SizedBox.square(dimension: 56),
                    ),
                  ),
                ),
              ),
            );
          },
          pumpBeforeTest: (tester) async {
            changed.value = true;
            await tester.pump();
            await tester.pump(Duration(milliseconds: elapsed));
          },
        );
      }
    },
  );
}
