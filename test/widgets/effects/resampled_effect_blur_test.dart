import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/src/widgets/effects/resampled_effect_blur.dart';

void main() {
  test('when the blur is already narrow, it should skip downsampling', () {
    expect(ResampledEffectBlur().filter(sigma: 0.25, pixelsPerUnit: 3, shortestSide: 52), isNull);
  });

  test('when downsampling leaves too few pixels, it should keep the original blur', () {
    expect(ResampledEffectBlur().filter(sigma: 14, pixelsPerUnit: 3, shortestSide: 24), isNull);
  });

  test('when the same blur is drawn twice, it should retain the filter', () {
    final blur = ResampledEffectBlur();
    final filter = blur.filter(sigma: 7, pixelsPerUnit: 3, shortestSide: 52)!;
    expect(blur.filter(sigma: 7, pixelsPerUnit: 3, shortestSide: 52), same(filter));
  });

  test('when the raster scale changes, it should keep the reduced kernel at the same physical size', () {
    final blur = ResampledEffectBlur();
    final old = blur.filter(sigma: 7, pixelsPerUnit: 3, shortestSide: 52)!;
    final filter = blur.filter(sigma: 7, pixelsPerUnit: 2, shortestSide: 52)!;
    expect(
      [old.toString(), filter.toString()],
      [
        contains('blur(0.6, 0.6, decal)'),
        contains('blur(0.9, 0.9, decal)'),
      ],
    );
  });

  testWidgets('when view density changes, it should sample the current physical scale', (tester) async {
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetDevicePixelRatio);
    const key = ValueKey('blurred box');
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(devicePixelRatio: 1),
        child: Center(
          child: SizedBox(key: key, width: 160, height: 52),
        ),
      ),
    );
    final box = tester.renderObject<RenderBox>(find.byKey(key));
    final blur = ResampledEffectBlur();
    final old = blur.filterFor(box, 7);
    tester.view.devicePixelRatio = 2;
    await tester.pump();

    expect(
      [old.toString(), blur.filterFor(box, 7).toString()],
      [contains('blur(0.6, 0.6, decal)'), contains('blur(0.9, 0.9, decal)')],
    );
  });
}
