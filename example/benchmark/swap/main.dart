import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

import '../contour/contour_benchmark_cpu_affinity.dart';
import 'onboarding_blur_scene.dart';

/// Profile with the default suite or pass comma-separated cases as a route.
void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final parts = binding.platformDispatcher.defaultRouteName.replaceFirst('/', '').split('/');
  final mask = parts.length == 2 ? parts.first : 'normal';
  const defaultScenarios = ['tile', 'rows', 'burst', 'custom', 'panel'];
  const scenarios = [
    ...defaultScenarios,
    'onboarding',
    'onboardingExact',
    'onboardingRows',
    'onboardingRowsTogether',
    'onboardingRowsGrouped',
    'onboardingRowsGroupedExact',
    'onboardingSharp',
    'onboardingComposited',
    'onboardingMotion',
  ];
  final cases = parts.last.isEmpty ? defaultScenarios : parts.last.split(',');
  if (parts.length > 2 || !cases.every(scenarios.contains)) {
    throw FormatException('Expected /[normal|hex mask]/ followed by cases from $scenarios');
  }
  final scene = ValueNotifier('tile');
  final revision = ValueNotifier(0);
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFFF6F6F6),
        child: Center(
          child: ValueListenableBuilder<String>(
            valueListenable: scene,
            builder: (_, name, _) => _Scene(key: ValueKey(name), name: name, revision: revision),
          ),
        ),
      ),
    ),
  );
  unawaited(_measure(binding, cases, scene, revision, mask));
}

Future<void> _measure(
  WidgetsBinding binding,
  List<String> cases,
  ValueNotifier<String> scene,
  ValueNotifier<int> revision,
  String mask,
) async {
  final frames = <ui.FrameTiming>[];
  final collect = frames.addAll;
  binding.addTimingsCallback(collect);
  debugPrintSynchronously('SWAP ready shader=${ui.ImageFilter.isShaderFilterSupported}');
  await Future<void>.delayed(const Duration(seconds: 3));
  for (final name in cases) {
    if (mask != 'normal') {
      final affinity = ContourBenchmarkCpuAffinity.apply(mask, onThread: (_) {});
      debugPrintSynchronously('SWAP pin $mask ${jsonEncode(affinity)}');
      if (affinity['all_threads_restricted'] != true) {
        throw StateError('Failed to restrict benchmark threads to $mask');
      }
    }
    scene.value = name;
    await binding.endOfFrame;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final interval = name == 'burst' ? 105000 : 380000;
    var nextSwitch = 0;
    int? firstVsync;
    final done = Completer<void>();
    final ticker = Ticker((elapsed) {
      if (elapsed.inMicroseconds >= nextSwitch) {
        revision.value++;
        firstVsync ??= binding.currentSystemFrameTimeStamp.inMicroseconds;
        nextSwitch += interval;
      }
      if (elapsed.inMicroseconds >= 5200000 && !done.isCompleted) done.complete();
    });
    frames.clear();
    debugPrintSynchronously('SWAP start $name');
    ticker.start();
    await done.future;
    ticker.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final start = firstVsync!;
    final data = <List<int>>[];
    for (final frame in frames) {
      final vsync = frame.timestampInMicroseconds(ui.FramePhase.vsyncStart);
      if (vsync < start || vsync - start > 5200000) continue;
      data.add([
        vsync - start,
        frame.buildDuration.inMicroseconds,
        frame.rasterDuration.inMicroseconds,
        frame.totalSpan.inMicroseconds,
      ]);
    }
    for (var i = 0; i < data.length; i += 20) {
      debugPrintSynchronously('SWAP frames $name ${jsonEncode(data.skip(i).take(20).toList())}');
    }
    final warm = data.where((frame) => frame.first >= 800000 && frame.first < 5100000).toList();
    List<int> percentiles(int column) {
      final samples = warm.map((frame) => frame[column]).toList()..sort();
      return [
        for (final fraction in [0.5, 0.95, 0.99]) samples[((samples.length - 1) * fraction).floor()],
      ];
    }

    if (warm.isEmpty) throw StateError('No frame timings for $name. Use a profile build.');
    debugPrintSynchronously('SWAP epoch $name $start');
    debugPrintSynchronously('SWAP summary $name n=${warm.length} uiUs=${percentiles(1)} rasterUs=${percentiles(2)}');
    debugPrintSynchronously('SWAP end $name');
  }
  binding.removeTimingsCallback(collect);
  debugPrintSynchronously('SWAP done');
}

class _Scene extends StatelessWidget {
  const new({required super.key, required this.name, required this.revision});
  final String name;
  final ValueNotifier<int> revision;

  @override
  Widget build(BuildContext context) {
    if (name.startsWith('onboarding')) {
      return OnboardingBlurScene(
        count: name.startsWith('onboardingRows') ? 6 : 1,
        moveTogether: name == 'onboardingRowsTogether',
        grouped: name.startsWith('onboardingRowsGrouped'),
        exact: name == 'onboardingExact' || name == 'onboardingRowsGroupedExact',
        blur: name == 'onboardingSharp' ? 0 : 14,
        composited: name == 'onboardingComposited',
        motion: name == 'onboardingMotion',
        start: revision,
      );
    }
    final count = switch (name) {
      'tile' || 'panel' => 1,
      'rows' => 10,
      _ => 24,
    };
    return Wrap(
      children: [
        for (var index = 0; index < count; index++)
          SizedBox(
            width: name == 'rows'
                ? 320
                : name == 'panel'
                ? 300
                : 56,
            height: name == 'panel' ? 160 : 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ValueListenableBuilder<int>(
                  valueListenable: revision,
                  builder: (_, value, _) => Swap(
                    effect: name == 'custom'
                        ? const _Slide()
                        : const ScaleBlurSwapEffect(
                            duration: Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                            scale: 0.8,
                            blur: 6,
                          ),
                    child: SizedBox(
                      key: ValueKey(value),
                      width: name == 'panel' ? 300 : 42,
                      height: name == 'panel' ? 160 : 42,
                      child: name == 'panel'
                          ? ColoredBox(
                              color: value.isOdd ? const Color(0xFF0059A6) : const Color(0xFFF46431),
                              child: Center(child: Text('Panel $value')),
                            )
                          : value.isOdd
                          ? const _Spinner()
                          : const _Icon(),
                    ),
                  ),
                ),
                if (name == 'rows')
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: 14),
                      child: Text(
                        'Address line\nSecondary label',
                        style: TextStyle(color: Color(0xFF444444), fontSize: 15),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Icon extends StatelessWidget {
  const new();
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFF888888)),
    child: Center(
      child: Text('A', style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 20)),
    ),
  );
}

class _Spinner extends StatefulWidget {
  const new();
  @override
  State<_Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<_Spinner> with SingleTickerProviderStateMixin {
  late final _rotation = AnimationController(vsync: this, duration: const Duration(milliseconds: 400))..repeat();
  @override
  Widget build(BuildContext context) => Center(
    child: RotationTransition(
      turns: _rotation,
      child: const CustomPaint(size: Size.square(32), painter: _Arc()),
    ),
  );
  @override
  void dispose() {
    _rotation.dispose();
    super.dispose();
  }
}

class _Arc extends CustomPainter {
  const new();
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x334A5CFF);
    final rect = (Offset.zero & size).deflate(2);
    canvas
      ..drawOval(rect, pen)
      ..drawArc(rect, 0, 1.57079632679, false, pen..color = const Color(0xFF4A5CFF));
  }

  @override
  bool shouldRepaint(_Arc oldDelegate) => false;
}

class _Slide extends SwapEffect {
  const new() : super(duration: const Duration(milliseconds: 350));
  @override
  void applyIncoming(double progress, EffectTransform transform) {
    transform
      ..translate(x: 18 * (1 - progress), y: 0)
      ..fade(progress);
  }

  @override
  void applyOutgoing(double progress, EffectTransform transform) {
    transform
      ..translate(x: -18 * progress, y: 0)
      ..fade(1 - progress);
  }
}
