import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('when reading device specifications, it should return the supported hardware values', (tester) async {
    const device = Device();
    final specs = device.specs;
    final readings = await tester.runAsync(
      () => (specs.model, specs.physicalMemoryBytes, specs.processorCount, specs.maxCpuFrequencyMHz).wait,
    );
    final (model, memory, count, frequency) = readings!;
    expect(
      [model, memory, count, frequency],
      [
        if (Platform.isWindows) isNull else if (Platform.isLinux) anyOf(isNull, isNotEmpty) else isNotEmpty,
        greaterThan(0),
        greaterThan(0),
        if (Platform.isAndroid || Platform.isLinux) anyOf(isNull, greaterThan(0)) else isNull,
      ],
    );
  });
}
