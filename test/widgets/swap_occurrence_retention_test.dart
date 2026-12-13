import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

void main() {
  const effects = [BlurSwapEffect(), ScaleBlurSwapEffect()];
  for (final effect in effects) {
    final name = effect.runtimeType;

    Widget scene(Widget child) => MediaQuery(
      data: const MediaQueryData(),
      child: Center(
        child: Swap(effect: effect, child: child),
      ),
    );

    testWidgets('when $name settles, it should retain the incoming child layout', (tester) async {
      final newActivity = _Activity();
      await tester.pumpWidget(scene(_ObservedChild(key: const ValueKey('old'), activity: _Activity())));
      await tester.pumpWidget(scene(_ObservedChild(key: const ValueKey('new'), activity: newActivity)));
      final settled = newActivity.layouts;
      await tester.pumpAndSettle();
      expect(newActivity.layouts, settled);
    });

    testWidgets('when $name settles, it should keep the incoming child attached', (tester) async {
      final newActivity = _Activity();
      await tester.pumpWidget(scene(_ObservedChild(key: const ValueKey('old'), activity: _Activity())));
      await tester.pumpWidget(scene(_ObservedChild(key: const ValueKey('new'), activity: newActivity)));
      await tester.pumpAndSettle();
      expect(newActivity.lifecycle, isEmpty);
    });

    testWidgets('when $name settles, it should preserve the incoming child ambient focus', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      FocusNode? ambient;
      final incoming = Builder(
        key: const ValueKey('new'),
        builder: (context) {
          ambient = Focus.of(context);
          return const SizedBox.square(dimension: 45);
        },
      );
      await tester.pumpWidget(
        Focus(
          focusNode: focus,
          child: scene(const SizedBox(key: ValueKey('old'))),
        ),
      );
      await tester.pumpWidget(Focus(focusNode: focus, child: scene(incoming)));
      await tester.pumpAndSettle();
      expect(ambient, same(focus));
    });

    testWidgets('when $name settles, it should deliver presses to the live incoming child', (tester) async {
      final presses = <String>[];
      Widget press(String name) => GestureDetector(
        key: ValueKey(name),
        onTap: () => presses.add(name),
        behavior: HitTestBehavior.opaque,
        child: const SizedBox.square(dimension: 44),
      );
      await tester.pumpWidget(scene(press('old')));
      await tester.pumpWidget(scene(press('new')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const ValueKey('new')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('new')));
      expect(presses, ['new', 'new']);
    });

    testWidgets('when $name retains the incoming child, it should keep its focus after settling', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(scene(const SizedBox(key: ValueKey('old'))));
      await tester.pumpWidget(
        scene(
          Focus(
            key: const ValueKey('new'),
            focusNode: focus,
            child: const SizedBox.square(dimension: 44),
          ),
        ),
      );
      focus.requestFocus();
      await tester.pumpAndSettle();
      expect(focus.hasPrimaryFocus, isTrue);
    });

    testWidgets('when $name incoming size changes mid-exchange, it should resize the slot', (tester) async {
      final width = ValueNotifier<double>(50);
      addTearDown(width.dispose);
      await tester.pumpWidget(scene(const SizedBox(key: ValueKey('old'), width: 30, height: 30)));
      await tester.pumpWidget(
        scene(
          ValueListenableBuilder<double>(
            key: const ValueKey('new'),
            valueListenable: width,
            builder: (context, value, child) => SizedBox(width: value, height: 40),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 75));
      width.value = 90;
      await tester.pump();
      expect(tester.getSize(find.byType(Swap)), const Size(90, 40));
    });
  }
}

final class _Activity {
  final lifecycle = <String>[];
  int layouts = 0;
}

class _ObservedChild extends StatefulWidget {
  const new({required this.activity, super.key});

  final _Activity activity;

  @override
  State<_ObservedChild> createState() => _ObservedChildState();
}

class _ObservedChildState extends State<_ObservedChild> {
  @override
  void activate() {
    super.activate();
    widget.activity.lifecycle.add('activate');
  }

  @override
  void deactivate() {
    widget.activity.lifecycle.add('deactivate');
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    MediaQuery.textScalerOf(context);
    return _ObservedLeaf(widget.activity);
  }
}

class _ObservedLeaf extends LeafRenderObjectWidget {
  const new(this.activity);

  final _Activity activity;

  @override
  RenderBox createRenderObject(BuildContext context) => _ObservedRenderBox(activity);
}

class _ObservedRenderBox extends RenderBox {
  new(this.activity);

  final _Activity activity;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    if (hasSize) activity.lifecycle.add('reattach');
  }

  @override
  void detach() {
    activity.lifecycle.add('detach');
    super.detach();
  }

  @override
  void performLayout() {
    activity.layouts++;
    size = constraints.constrain(const Size(82, 35));
  }
}
