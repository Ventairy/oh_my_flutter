import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../motion/motion.dart';
import '../transition_preparation/prepared_transition.dart';

part 'effects/blur_swap_effect.dart';
part 'effects/scale_blur_swap_effect.dart';
part 'render_swap_layout.dart';
part 'swap_application.dart';
part 'swap_effect.dart';
part 'swap_exchange.dart';
part 'swap_layer.dart';
part 'swap_layout.dart';

/// Animates the replacement of one widget with another.
///
/// The first child appears immediately. Change its type or key to start an
/// exchange. For example, give a changing label a [ValueKey] of its text.
/// Each outgoing child finishes independently, even if its key returns.
/// Only the latest child determines size and receives interaction.
///
/// See the [Swap guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/swap.md).
class Swap extends StatefulWidget {
  /// Displays [child] and uses [effect] whenever its identity changes.
  const new({required this.child, required this.effect, super.key}) : progress = null, outgoing = null;

  /// Scrubs between two children using a gesture or another transition.
  ///
  /// Both children stay mounted, even at the endpoints. Drive [progress]
  /// from zero to one or back again. The caller controls easing, timing
  /// and reduced motion. Only [incoming] sets the size and accepts input.
  const new driven({
    required Animation<double> this.progress,
    required Widget this.outgoing,
    required Widget incoming,
    required this.effect,
    super.key,
  }) : child = incoming;

  /// The external timeline, or null for automatic swaps.
  final Animation<double>? progress;

  /// The child leaving in a driven swap, or null for automatic swaps.
  final Widget? outgoing;

  /// The destination of the exchange.
  Widget get incoming => child;

  /// The current content. Use distinct global keys for overlapping children.
  final Widget child;

  /// The visual treatment. Automatic swaps pick up changes on the next
  /// exchange. Driven swaps ignore the effect's duration and curve.
  final SwapEffect effect;

  @override
  State<Swap> createState() => _SwapState();
}

class _SwapState extends State<Swap> with TickerProviderStateMixin {
  final _exchanges = <_SwapExchange>[];
  _SwapLayer? _entrance;
  GlobalKey _childKey = GlobalKey();
  bool _skip = false;
  bool _keepRestingRenderer = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _skip =
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        (MediaQuery.maybeReduceMotionOf(context) ?? false) ||
        !TickerMode.valuesOf(context).enabled;
    if (_skip) _settle();
  }

  @override
  void didUpdateWidget(Swap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.progress != null || oldWidget.progress != null) {
      _keepRestingRenderer = false;
      if (_exchanges.isNotEmpty) _settle();
      return;
    }
    if (Widget.canUpdate(oldWidget.child, widget.child)) return;

    // A returning local key starts a fresh entrance, just like any other key.
    final previous = KeyedSubtree(key: _childKey, child: oldWidget.child);
    _childKey = GlobalKey();
    _keepRestingRenderer = false;
    if (_skip) return;

    final exchange = _SwapExchange(
      vsync: this,
      effect: widget.effect,
      previous: previous,
      interrupted: _entrance,
      onFinish: _finish,
    );
    _exchanges.add(exchange);
    _entrance = exchange.entrance;
    _keepRestingRenderer =
        widget.effect.runtimeType == BlurSwapEffect || widget.effect.runtimeType == ScaleBlurSwapEffect;
    exchange.start();
  }

  void _finish(_SwapExchange exchange) {
    setState(() {
      if (_entrance == exchange.entrance) _entrance = null;
      _exchanges.remove(exchange);
      exchange.dispose();
    });
  }

  void _settle() {
    for (final exchange in _exchanges) {
      exchange.dispose();
    }
    _exchanges.clear();
    _entrance = null;
  }

  @override
  void dispose() {
    _settle();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.progress case final progress?) {
      final sides = _SwapApplication.driven(widget.effect);
      return _SwapLayout(
        children: [
          _SwapLayer.excludeInteraction(
            child: EffectRenderer.build(effect: sides.outgoing, progress: progress, child: widget.outgoing!),
          ),
          EffectRenderer.build(effect: sides.incoming, progress: progress, child: widget.incoming),
        ],
      );
    }
    assert(widget.effect.duration > Duration.zero, 'duration must be positive.');
    final current = KeyedSubtree(key: _childKey, child: widget.child);
    final presented = _entrance?.wrap(current) ?? (_keepRestingRenderer ? EffectRenderer.resting(current) : current);
    return _SwapLayout(children: [for (final exchange in _exchanges) exchange.outgoing, presented]);
  }
}
