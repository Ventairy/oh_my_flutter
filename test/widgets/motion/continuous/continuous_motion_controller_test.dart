import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  test('when commands arrive before attachment, it should retain only sustained activation', () {
    final movement = ContinuousMotionController();
    addTearDown(movement.dispose);
    final states = [movement.isActive];
    movement
      ..addListener(() => states.add(movement.isActive))
      ..start()
      ..start()
      ..attack()
      ..attack()
      ..start()
      ..stop();
    expect(states, [false, true, false, false, true, false]);
  });
}
