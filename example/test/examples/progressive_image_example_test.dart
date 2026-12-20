import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter_example/examples/progressive_image_example.dart';

void main() {
  testWidgets('when enlarged, it should reuse the thumbnail as the preview', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: ProgressiveImageExample())));
    final image = find.byType(ProgressiveImage);
    final thumbnail = tester.widget<ProgressiveImage>(image).ranking.single;
    await tester.tap(find.text('Enlarge image'));
    await tester.pump();
    expect(tester.widget<ProgressiveImage>(image).ranking, [isA<AssetImage>(), thumbnail]);
  });
}
