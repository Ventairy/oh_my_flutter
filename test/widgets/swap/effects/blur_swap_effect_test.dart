import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  Widget scene(int id, {double blur = 14}) => Center(
    child: Swap(
      effect: BlurSwapEffect(blur: blur),
      child: ColoredBox(key: ValueKey(id), color: const Color(0xFF336699), child: const SizedBox.square(dimension: 40)),
    ),
  );

  testWidgets('when focus changes, it should crossfade and blur without scaling', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.pumpWidget(scene(1));
    await tester.pumpWidget(scene(2));
    await tester.pump(const Duration(milliseconds: 75));
    expect(
      [
        for (final layer in tester.layers.whereType<ImageFilterLayer>())
          (
            layer.imageFilter,
            (layer.parent! as OpacityLayer).alpha,
            layer.firstChild.runtimeType,
          ),
      ],
      [
        (ui.ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5, tileMode: TileMode.decal), 191, PictureLayer),
        (ui.ImageFilter.blur(sigmaX: 10.5, sigmaY: 10.5, tileMode: TileMode.decal), 64, PictureLayer),
      ],
    );
  });

  testWidgets('when blur is zero, it should crossfade without filters', (tester) async {
    await tester.pumpWidget(scene(1, blur: 0));
    await tester.pumpWidget(scene(2, blur: 0));
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      (
        tester.layers.whereType<ImageFilterLayer>().length,
        tester.layers.whereType<OpacityLayer>().where((l) => l.alpha == 128).length,
      ),
      (0, 2),
    );
  });

  for (final invalid in [-1.0, double.nan, double.infinity]) {
    test('when blur is $invalid, it should reject the effect', () {
      expect(() => BlurSwapEffect(blur: invalid), throwsAssertionError);
    });
  }
}
