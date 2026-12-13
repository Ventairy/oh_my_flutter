import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/src/widgets/effects/blur_resampling_budget.dart';

void main() {
  test('when several blurs overlap, it should allow the reduced filter only for a single pair', () {
    final pipeline = Object();
    final budget = BlurResamplingBudget.forPipeline(pipeline)
      ..add()
      ..add();
    final singlePair = budget.canResample;
    BlurResamplingBudget.forPipeline(pipeline).add();
    final overlapping = budget.canResample;
    budget.remove();

    expect((singlePair, overlapping, budget.canResample), (true, false, true));
  });

  test('when blurs belong to different pipelines, it should count them separately', () {
    BlurResamplingBudget.forPipeline(Object())
      ..add()
      ..add()
      ..add();

    expect(BlurResamplingBudget.forPipeline(Object()).canResample, isTrue);
  });
}
