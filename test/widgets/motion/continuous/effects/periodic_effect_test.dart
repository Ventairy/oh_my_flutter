import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  testWidgets('when a frame spans several periods, it should apply the curve within the current cycle', (tester) async {
    const key = Key('floating child');
    await tester.pumpWidget(
      const Motion.continuous(
        effect: .floating(distance: 9, period: Duration(milliseconds: 400), curve: Curves.decelerate),
        child: SizedBox(key: key),
      ),
    );
    final child = find.byKey(key);
    final origin = tester.getCenter(child);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getCenter(child) - origin, const Offset(0, 9));
  });
}
