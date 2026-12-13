import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when blur changes, it should reuse its child recording', (tester) async {
    var paints = 0;
    await tester.pumpWidget(
      _scene(
        effects: const [_AnimatedBlur()],
        painter: _PaintCounter(() => paints++),
      ),
    );
    await tester.pump();
    final initialPaints = paints;

    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    final imageFilter = tester.layers.whereType<ImageFilterLayer>().single.imageFilter;

    expect((paints, imageFilter), (initialPaints, _filter(3)));
  });

  testWidgets('when multiple effects use the same blur sigma, it should reuse the Gaussian filter', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            Motion.driven(
              effect: _AnimatedBlur(),
              progress: AlwaysStoppedAnimation(0.5),
              child: SizedBox.square(dimension: 40),
            ),
            Motion.driven(
              effect: _AnimatedBlur(),
              progress: AlwaysStoppedAnimation(0.5),
              child: SizedBox.square(dimension: 40),
            ),
          ],
        ),
      ),
    );
    final filters = tester.layers.whereType<ImageFilterLayer>().map((layer) => layer.imageFilter);
    expect(filters.last, same(filters.first));
  });

  testWidgets('when a child fades into blur, it should combine opacity with the filtered output', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final compositing = ValueNotifier(false);
    addTearDown(compositing.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: Motion.list(
            effects: const [_AnimatedBlur(), FadeInMotionEffect()],
            child: ValueListenableBuilder<bool>(
              valueListenable: compositing,
              builder: (context, needsCompositing, child) => needsCompositing ? RepaintBoundary(child: child) : child!,
              child: const ColoredBox(color: Color(0xFF224488), child: SizedBox(width: 48, height: 32)),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final filter = tester.layers.whereType<ImageFilterLayer>().single;
    final picture = (filter.firstChild! as PictureLayer).picture;
    await tester.pump(const Duration(milliseconds: 100));
    final retainedPicture = (filter.firstChild! as PictureLayer).picture;
    final filterWithFade = filter.imageFilter;
    final sharpOpacity = (filter.parent! as OpacityLayer).alpha;
    compositing.value = true;
    await tester.pump();
    final compositedOpacity = (filter.parent! as OpacityLayer).alpha;
    final composedChildFilter = filter.imageFilter;
    final childIsComposited = filter.firstChild is OffsetLayer;
    compositing.value = false;
    await tester.pump();
    final restoredPicture = filter.firstChild is PictureLayer;

    expect(
      (
        retainedPicture,
        filter.imageFilter,
        sharpOpacity,
        composedChildFilter,
        compositedOpacity,
        childIsComposited,
        restoredPicture,
      ),
      (picture, filterWithFade, 255, _filter(4), 170, true, true),
    );
  }, skip: ui.ImageFilter.isShaderFilterSupported);

  testWidgets('when filtered content overlaps, it should preserve group opacity', (tester) async {
    final boundary = GlobalKey();
    const child = SizedBox.square(
      dimension: 36,
      child: Stack(
        alignment: Alignment.topLeft,
        children: [
          Positioned(left: 2, top: 3, width: 23, height: 24, child: ColoredBox(color: Color(0xFF184454))),
          Positioned(
            left: 12,
            top: 11,
            width: 22,
            height: 24,
            child: RepaintBoundary(child: ColoredBox(color: Color(0xAB3D805D))),
          ),
        ],
      ),
    );
    Future<ByteData?> render(Widget content) async {
      await tester.pumpWidget(
        Center(
          child: RepaintBoundary(
            key: boundary,
            child: ColoredBox(
              color: const Color(0xFFFFFFFF),
              child: SizedBox.square(dimension: 72, child: Center(child: content)),
            ),
          ),
        ),
      );
      return await tester.runAsync(() async {
        final image = await tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary)).toImage(pixelRatio: 3);
        try {
          return (await image.toByteData())!;
        } finally {
          image.dispose();
        }
      });
    }

    final reference = (await render(
      ImageFiltered(
        imageFilter: _filter(4),
        child: const Opacity(opacity: 0.5, child: child),
      ),
    ))!;
    final optimized = (await render(
      const Motion.driven(
        effect: _BlurAndFade(),
        progress: AlwaysStoppedAnimation(0.5),
        child: child,
      ),
    ))!;
    final maximumChannelDifference = Iterable<int>.generate(
      reference.lengthInBytes,
      (index) => (reference.getUint8(index) - optimized.getUint8(index)).abs(),
    ).reduce(math.max);

    expect(maximumChannelDifference, lessThanOrEqualTo(3));
  });

  testWidgets('when a blurred glyph is too large for the atlas, it should apply opacity in the same layer', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = const Size(6000, 6000);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: TextMotion(
          startup: MotionStartup.hold,
          effect: _BlurAndFade(),
          child: Text('A', style: TextStyle(fontSize: 1000)),
        ),
      ),
    );

    expect(tester.renderObject(find.byType(TextMotion)), paintsExactlyCountTimes(#saveLayer, 1));
  });

  testWidgets('when content changes on a blur tick, it should paint the new content', (tester) async {
    final repaint = ChangeNotifier();
    addTearDown(repaint.dispose);
    var paints = 0;
    await tester.pumpWidget(
      _scene(
        effects: const [_AnimatedBlur()],
        painter: _PaintCounter(() => paints++, repaint: repaint),
      ),
    );
    await tester.pump();
    final initialPaints = paints;

    repaint.notifyListeners();
    await tester.pump(const Duration(milliseconds: 100));
    final imageFilter = tester.layers.whereType<ImageFilterLayer>().single.imageFilter;

    expect((paints, imageFilter), (initialPaints + 1, _filter(3)));
  });

  testWidgets('when blur, opacity and translation change together, it should retain the child recording', (
    tester,
  ) async {
    var paints = 0;
    await tester.pumpWidget(
      _scene(
        effects: const [
          _AnimatedBlur(),
          FadeInMotionEffect(),
          MoveMotionEffect(begin: Offset(10, 0), end: Offset(40, 0)),
        ],
        painter: _PaintCounter(() => paints++),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final initialPaints = paints;

    await tester.pump(const Duration(milliseconds: 100));
    final imageFilter = tester.layers.whereType<ImageFilterLayer>().single;
    final opacity = imageFilter.parent! as OpacityLayer;
    final transform = imageFilter.firstChild! as TransformLayer;

    final filterAt200 = imageFilter.imageFilter;
    final alphaAt200 = opacity.alpha;
    final firstMatrix = transform.transform!;
    final positionAt200 = firstMatrix.getTranslation().x;

    await tester.pump(const Duration(milliseconds: 10));
    final secondMatrix = transform.transform!;
    final positionAt210 = secondMatrix.getTranslation().x;
    await tester.pump(const Duration(milliseconds: 10));
    final lastMatrix = transform.transform!;

    expect(
      (
        paints,
        filterAt200,
        alphaAt200,
        (positionAt200.round(), positionAt210.round(), lastMatrix.getTranslation().x.round()),
        identical(firstMatrix, secondMatrix),
        identical(firstMatrix, lastMatrix),
      ),
      (initialPaints, _filter(4), 170, (30, 31, 32), false, true),
    );
  });
}

Widget _scene({
  required List<MotionEffect> effects,
  required CustomPainter painter,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: Motion.list(
      effects: effects,
      child: CustomPaint(size: const Size(50, 30), painter: painter),
    ),
  ),
);

ui.ImageFilter _filter(double sigma) => ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal);

class _AnimatedBlur extends MotionEffect {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform.blur(2 + progress * 3);
  }
}

class _BlurAndFade extends MotionEffect {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..blur(4)
      ..fade(0.5);
  }
}

class _PaintCounter extends CustomPainter {
  const new(this.onPaint, {super.repaint});

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) {
    onPaint();
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xff26384f));
  }

  @override
  bool shouldRepaint(covariant _PaintCounter oldDelegate) => false;
}
