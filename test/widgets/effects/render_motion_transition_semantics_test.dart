import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  Widget scene(Widget child) => Directionality(
    textDirection: TextDirection.ltr,
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      child: Align(alignment: Alignment.topLeft, child: child),
    ),
  );

  Widget motion(Animation<double> progress, {required bool excluding}) => ExcludeSemantics(
    excluding: excluding,
    child: Motion.driven(
      progress: progress,
      effect: const .custom(_MoveBlur()),
      child: Semantics(
        key: const ValueKey('moving label'),
        label: 'moving label',
        container: true,
        child: const SizedBox(width: 20, height: 10),
      ),
    ),
  );

  testWidgets('when a swap scales its exit, it should leave excluded semantics clean', (tester) async {
    final progress = AnimationController(vsync: tester, value: 0.2);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      scene(
        Swap.driven(
          progress: progress,
          outgoing: Semantics(label: 'leaving', child: const SizedBox.square(dimension: 20)),
          incoming: Semantics(label: 'arriving', child: const SizedBox.square(dimension: 20)),
          effect: const ScaleBlurSwapEffect(),
        ),
      ),
    );
    final exclusion = tester.renderObject<RenderExcludeSemantics>(find.byType(ExcludeSemantics));

    progress.value = 0.4;

    expect(exclusion.debugNeedsSemanticsUpdate, isFalse);
  });

  testWidgets('when an exposed motion moves, it should invalidate its semantic geometry', (tester) async {
    final progress = AnimationController(vsync: tester);
    addTearDown(progress.dispose);
    await tester.pumpWidget(scene(motion(progress, excluding: false)));
    final exclusion = tester.renderObject<RenderExcludeSemantics>(find.byType(ExcludeSemantics));

    progress.value = 0.5;

    expect(exclusion.debugNeedsSemanticsUpdate, isTrue);
  });

  testWidgets('when a moved child is exposed, it should use its current visible bounds', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    final progress = AnimationController(vsync: tester);
    addTearDown(progress.dispose);
    await tester.pumpWidget(scene(motion(progress, excluding: true)));
    progress.value = 0.7;
    await tester.pump();

    await tester.pumpWidget(scene(motion(progress, excluding: false)));

    final label = find.byKey(const ValueKey('moving label'));
    final node = tester.getSemantics(label);
    final transform = Matrix4.identity();
    for (SemanticsNode? ancestor = node; ancestor != null; ancestor = ancestor.parent) {
      if (ancestor.transform case final matrix?) transform.leftMultiply(matrix);
    }
    expect(MatrixUtils.transformRect(transform, node.rect), tester.getRect(label));
  });
}

class _MoveBlur extends MotionEffectDelegate {
  const new();

  @override
  void apply(double progress, EffectTransform transform) {
    transform
      ..translate(x: 50 * progress, y: 0)
      ..blur(3);
  }
}
