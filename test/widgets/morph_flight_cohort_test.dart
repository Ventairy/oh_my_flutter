import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  for (final nested in [false, true]) {
    testWidgets(
      'when a ${nested ? 'nested' : 'standalone'} control lands, it should accept taps while an unrelated route flight continues',
      (tester) async {
        final button = MorphTarget(tag: #button);
        final icon = MorphTarget(tag: #icon, duration: const Duration(milliseconds: 300));
        final portrait = MorphTarget(tag: #portrait, duration: const Duration(seconds: 1));
        final navigator = GlobalKey<NavigatorState>();
        final tappedPages = <String>[];

        Widget page({required bool destination}) => Scaffold(
          body: Row(
            crossAxisAlignment: .start,
            children: [
              Morph(
                targets: [button],
                child: GestureDetector(
                  key: ValueKey(destination),
                  behavior: .opaque,
                  onTap: () => tappedPages.add(destination ? 'destination' : 'source'),
                  child: SizedBox.square(
                    dimension: 48,
                    child: nested ? Morph(targets: [icon], child: const SizedBox.square(dimension: 24)) : null,
                  ),
                ),
              ),
              Morph(
                targets: [portrait],
                child: SizedBox.square(dimension: destination ? 100 : 50),
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            navigatorObservers: [MorphNavigatorObserver()],
            home: page(destination: false),
          ),
        );
        await tester.pumpAndSettle();
        final buttonCenter = tester.getCenter(find.byKey(const ValueKey(false)));
        navigator.currentState!.push<void>(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 180),
            pageBuilder: (_, _, _) => page(destination: true),
          ),
        );
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump();
        await tester.pump();
        final during = (button.status.value, icon.status.value);
        if (nested) {
          await tester.pump(const Duration(milliseconds: 140));
          await tester.pump();
          await tester.pump();
        }
        await tester.tapAt(buttonCenter);
        final after = (button.status.value, portrait.status.value);
        await tester.pumpAndSettle();

        expect(
          [if (nested) during, after, tappedPages],
          [
            if (nested) (MorphTagStatus.flying, MorphTagStatus.flying),
            (MorphTagStatus.completed, MorphTagStatus.flying),
            ['destination'],
          ],
        );
      },
    );
  }
}
