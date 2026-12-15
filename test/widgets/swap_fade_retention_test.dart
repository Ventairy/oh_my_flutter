import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  for (final (change, effect) in [
    ('fades', const CrossfadeSwapEffect()),
    ('fades with zero blur', const BlurSwapEffect(blur: 0)),
    ('fades and moves', const _MovingFade()),
  ]) {
    testWidgets('when a swap $change, it should retain drawing until its content changes', (tester) async {
      final progress = AnimationController(vsync: tester, value: .25);
      final repaint = ChangeNotifier();
      addTearDown(progress.dispose);
      addTearDown(repaint.dispose);
      var exitPaints = 0;
      var entryPaints = 0;
      await tester.pumpWidget(
        Center(
          child: Swap.driven(
            progress: progress,
            effect: effect,
            outgoing: CustomPaint(size: const Size.square(40), painter: _CountPaint(() => exitPaints++)),
            incoming: CustomPaint(
              size: const Size.square(40),
              painter: _CountPaint(() => entryPaints++, repaint: repaint),
            ),
          ),
        ),
      );
      for (final p in [.35, .49, .61, .75]) {
        progress.value = p;
        await tester.pump();
      }
      repaint.notifyListeners();
      await tester.pump();
      expect((exitPaints, entryPaints), (1, 2));
    });
  }

  for (final (change, moved, composited) in [
    ('fades', false, true),
    ('fades and moves uncomposited artwork', true, false),
    ('fades and moves composited artwork', true, true),
  ]) {
    testWidgets('when a swap $change, it should match Flutter painting', (tester) async {
      final actualKey = GlobalKey();
      final expectedKey = GlobalKey();
      final progress = AnimationController(vsync: tester);
      addTearDown(progress.dispose);
      final first = _Artwork(const Color(0xffad613f), composited: composited);
      final second = _Artwork(const Color(0xff435a99), composited: composited, dimension: 41.5);
      const phases = [0.0, .1, .25, .5, .9, 1.0];

      Widget fade(Widget child, double alpha, double distance) => Opacity(
        opacity: alpha,
        child: moved && distance != 0
            ? Transform.translate(
                offset: Offset(7.5 * distance, 1.75 * distance),
                child: Transform.rotate(angle: 4 * math.pi / 180 * distance, child: child),
              )
            : child,
      );

      Widget surface(GlobalKey key, Widget child) => RepaintBoundary(
        key: key,
        child: ColoredBox(
          color: const Color(0xfff7efe9),
          child: SizedBox.square(dimension: 56, child: Center(child: child)),
        ),
      );

      Future<Uint8List> capture(GlobalKey key) async {
        return (await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
          final image = await boundary.toImage(pixelRatio: 3);
          try {
            return (await image.toByteData())!.buffer.asUint8List();
          } finally {
            image.dispose();
          }
        }))!;
      }

      await tester.pumpWidget(
        Row(
          textDirection: TextDirection.ltr,
          children: [
            surface(
              actualKey,
              Swap.driven(
                progress: progress,
                effect: moved ? const _MovingFade() : const CrossfadeSwapEffect(),
                outgoing: first,
                incoming: second,
              ),
            ),
            surface(
              expectedKey,
              AnimatedBuilder(
                animation: progress,
                builder: (context, child) => Stack(
                  alignment: Alignment.center,
                  textDirection: TextDirection.ltr,
                  children: [
                    fade(first, 1 - progress.value, -progress.value),
                    fade(second, progress.value, 1 - progress.value),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
      final differences = <int>[];
      for (final phase in phases) {
        progress.value = phase;
        await tester.pump();
        final actual = await capture(actualKey);
        final expected = await capture(expectedKey);
        differences.add(
          [
            for (var i = 0; i < expected.length; i++)
              if (expected[i] != actual[i]) i,
          ].length,
        );
      }
      expect(differences, [0, 0, 0, 0, 0, 0]);
    });
  }

  testWidgets('when leaving and returning to a sharp endpoint, it should retain only the active fade layers', (
    tester,
  ) async {
    final progress = AnimationController(vsync: tester);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      Center(
        child: Swap.driven(
          progress: progress,
          effect: const BlurSwapEffect(blur: 0),
          outgoing: const _Artwork(Color(0xffad613f)),
          incoming: const _Artwork(Color(0xff435a99)),
        ),
      ),
    );

    List<OpacityLayer> opacityLayers() => tester.layers.whereType<OpacityLayer>().toList();
    final first = opacityLayers();
    progress.value = .25;
    await tester.pump();
    final fading = opacityLayers();
    progress.value = .65;
    await tester.pump();
    final retained = opacityLayers();
    progress.value = 1;
    await tester.pump();
    final last = opacityLayers();

    expect(
      (
        first.length,
        fading.length,
        retained.length,
        last.length,
        fading.asMap().entries.every(
          (entry) => identical(entry.value, retained[entry.key]),
        ),
      ),
      (0, 2, 2, 0, true),
    );
  });

  testWidgets('when a fade crosses zero translation, it should preserve both child paint positions', (tester) async {
    const exitKey = ValueKey('exit');
    const entryKey = ValueKey('entry');
    final progress = AnimationController(vsync: tester, value: .25);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      Center(
        child: Swap.driven(
          progress: progress,
          effect: const _IntermittentSlide(),
          outgoing: const SizedBox.square(key: exitKey, dimension: 40),
          incoming: const SizedBox.square(key: entryKey, dimension: 40),
        ),
      ),
    );
    (double, double) centers() => (
      tester.getCenter(find.byKey(exitKey)).dx,
      tester.getCenter(find.byKey(entryKey)).dx,
    );

    final positions = [centers()];
    for (final p in [.5, .75]) {
      progress.value = p;
      await tester.pump();
      positions.add(centers());
    }
    expect(positions, [(400.0, 400.0), (388.0, 412.0), (400.0, 400.0)]);
  });

  testWidgets('when a fading swap crosses zero sigma, it should remove and restore its filter layers', (tester) async {
    final progress = AnimationController(vsync: tester, value: .25);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      Center(
        child: Swap.driven(
          progress: progress,
          effect: const _IntermittentBlur(),
          outgoing: const _Artwork(Color(0xffad613f)),
          incoming: const _Artwork(Color(0xff435a99)),
        ),
      ),
    );
    final filters = <int>[tester.layers.whereType<ImageFilterLayer>().length];
    for (final p in [.5, .75]) {
      progress.value = p;
      await tester.pump();
      filters.add(tester.layers.whereType<ImageFilterLayer>().length);
    }
    expect(filters, [2, 0, 2]);
  });
}

class _CountPaint extends CustomPainter {
  new(this.count, {super.repaint});
  final VoidCallback count;

  @override
  void paint(Canvas canvas, Size size) {
    count();
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xffad613f));
  }

  @override
  bool shouldRepaint(covariant _CountPaint oldDelegate) => false;
}

class _Artwork extends StatelessWidget {
  const new(this.color, {this.composited = true, this.dimension = 36});
  final Color color;
  final bool composited;
  final double dimension;

  @override
  Widget build(BuildContext context) {
    const overlay = ColoredBox(color: Color(0xab3d805d));
    return SizedBox.square(
      dimension: dimension,
      child: Stack(
        alignment: Alignment.topLeft,
        textDirection: TextDirection.ltr,
        children: [
          Positioned(left: 2, top: 3, width: 23, height: 24, child: ColoredBox(color: color)),
          Positioned(
            left: 12,
            top: 11,
            width: 22,
            height: 24,
            child: composited ? const RepaintBoundary(child: overlay) : overlay,
          ),
        ],
      ),
    );
  }
}

class _IntermittentBlur extends SwapEffect {
  const new();

  @override
  void applyIncoming(double progress, EffectTransform transform) {
    transform
      ..fade(progress)
      ..blur(progress >= .4 && progress <= .6 ? 0 : 4);
  }

  @override
  void applyOutgoing(double progress, EffectTransform transform) {
    transform
      ..fade(1 - progress)
      ..blur(progress >= .4 && progress <= .6 ? 0 : 4);
  }
}

class _IntermittentSlide extends SwapEffect {
  const new();

  @override
  void applyIncoming(double progress, EffectTransform transform) {
    transform
      ..fade(progress)
      ..translate(x: progress >= .4 && progress <= .6 ? 12 : 0, y: 0);
  }

  @override
  void applyOutgoing(double progress, EffectTransform transform) {
    transform
      ..fade(1 - progress)
      ..translate(x: progress >= .4 && progress <= .6 ? -12 : 0, y: 0);
  }
}

class _MovingFade extends SwapEffect {
  const new();

  @override
  void applyIncoming(double progress, EffectTransform transform) {
    transform
      ..fade(progress)
      ..rotate(4 * (1 - progress))
      ..translate(x: 7.5 * (1 - progress), y: 1.75 * (1 - progress));
  }

  @override
  void applyOutgoing(double progress, EffectTransform transform) {
    transform
      ..fade(1 - progress)
      ..rotate(-4 * progress)
      ..translate(x: -7.5 * progress, y: -1.75 * progress);
  }
}
