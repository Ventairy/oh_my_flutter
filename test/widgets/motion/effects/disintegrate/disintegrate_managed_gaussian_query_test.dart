import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import 'disintegrate_test_harness.dart';
import 'large_particle_blur.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('when simultaneous captures need Gaussian support, it should share queries until a definitive answer', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1200, 1500);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var queries = 0;
    late Completer<bool?> response;
    final harness = DisintegrateTestHarness(
      tester,
      native: true,
      nativeGaussian: true,
      queryManagedGaussian: () {
        queries++;
        return response.future;
      },
    );
    final controllers = [MotionController(), MotionController()];
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          alignment: Alignment.center,
          children: [
            for (final controller in controllers)
              Motion.list(
                controller: controller,
                startup: .hold,
                interactive: true,
                effects: const [.custom(LargeParticleBlur())],
                child: const ColoredBox(color: Color(0xff603020), child: SizedBox(width: 240, height: 100)),
              ),
          ],
        ),
      ),
    );

    Future<int> playTogether({bool? supported, PlatformException? error}) async {
      response = Completer<bool?>();
      for (final controller in controllers) {
        controller.play();
      }
      await harness.prepare();
      if (error == null) {
        response.complete(supported);
      } else {
        response.completeError(error);
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      return queries;
    }

    final unanswered = await playTogether();
    final unavailable = await playTogether(error: PlatformException(code: 'unavailable'));
    final confirmed = await playTogether(supported: true);
    final cached = await playTogether();

    expect((unanswered, unavailable, confirmed, cached), (1, 2, 3, 3));
  }, skip: ui.ImageFilter.isShaderFilterSupported);
}
