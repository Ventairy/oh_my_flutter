import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when a driven swap reveals a mounted child, it should report when that child paints', (tester) async {
    const incoming = ValueKey('incoming');
    final progress = AnimationController(vsync: tester);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      Swap.driven(
        progress: progress,
        effect: const ScaleBlurSwapEffect(),
        outgoing: const SizedBox.square(dimension: 24),
        incoming: const SizedBox.square(key: incoming, dimension: 24),
      ),
    );

    final child = tester.renderObject(find.byKey(incoming));
    final paintsAtStart = child.parent!.paintsChild(child);
    progress.value = 1;
    await tester.pump();

    expect((paintsAtStart, child.parent!.paintsChild(child)), (false, true));
  });
}
