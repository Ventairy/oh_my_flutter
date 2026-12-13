import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  Widget scene(int revision, [SwapEffect effect = const ScaleBlurSwapEffect(scale: 0.75)]) => Center(
    child: Swap(
      effect: effect,
      child: ColoredBox(
        key: ValueKey(revision),
        color: const Color(0xFF123456),
        child: const SizedBox.square(dimension: 48),
      ),
    ),
  );

  testWidgets('when the entrance rounds to zero alpha, it should skip its blur layer', (tester) async {
    await tester.pumpWidget(scene(0));
    await tester.pumpWidget(scene(1));
    await tester.pump(const Duration(microseconds: 300));
    expect(tester.layers.whereType<ImageFilterLayer>(), hasLength(1));
  });

  testWidgets('when Skia scales a swap, it should retain both recordings without opacity layers', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.pumpWidget(scene(0));
    await tester.pumpWidget(scene(1));
    await tester.pump(const Duration(milliseconds: 75));
    final transforms = tester.layers
        .whereType<ImageFilterLayer>()
        .map((layer) => layer.firstChild! as TransformLayer)
        .toList();
    final pictures = [for (final layer in transforms) (layer.firstChild! as PictureLayer).picture];
    await tester.pump(const Duration(milliseconds: 75));
    expect(
      [
        for (final layer in tester.layers.whereType<ImageFilterLayer>())
          ((layer.firstChild! as TransformLayer).firstChild! as PictureLayer).picture,
      ],
      [same(pictures[0]), same(pictures[1])],
    );
  }, skip: ui.ImageFilter.isShaderFilterSupported);

  Iterable<double> widths(WidgetTester tester) => tester
      .renderObjectList<RenderBox>(
        find.descendant(
          of: find.byType(Swap),
          matching: find.byWidgetPredicate((widget) => widget is SingleChildRenderObjectWidget),
        ),
      )
      .map((box) => box.paintBounds.width)
      .where((width) => width > 48);

  testWidgets('when a blurred entrance is interrupted, it should include its frozen blur in the exit bounds', (
    tester,
  ) async {
    await tester.pumpWidget(scene(0));
    await tester.pumpWidget(scene(1));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpWidget(scene(2));
    // The interrupted child adds sigma 1.5 to sigma 4 in quadrature.
    expect(widths(tester), unorderedEquals([72.0, 74.0, 72.0]));
  });

  testWidgets('when a subclass has a mid-flight peak, it should still measure the full effect', (tester) async {
    await tester.pumpWidget(scene(0));
    await tester.pumpWidget(scene(1, const _Peak()));
    expect(widths(tester), contains(168.0));
  });
}

class _Peak extends ScaleBlurSwapEffect {
  const new();

  @override
  void applyIncoming(double progress, EffectTransform transform) {
    transform.blur(80 * progress * (1 - progress));
  }
}
