import 'package:flutter/widgets.dart';

/// Updates a subtree when an animation changes status, such as when
/// an entrance finishes and a button becomes available.
///
/// Value changes alone do not trigger a build. See the
/// [AnimationStatusBuilder guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/animation_status_builder.md).
class AnimationStatusBuilder extends StatefulWidget {
  /// Builds with the current status of [animation].
  const new({
    required this.animation,
    required this.builder,
    this.child,
    super.key,
  });

  /// The animation to observe. Its owner remains responsible for disposal.
  final Animation<Object?> animation;

  /// Builds with the current status and the optional [child].
  final ValueWidgetBuilder<AnimationStatus> builder;

  /// Content that can be reused across status changes.
  final Widget? child;

  @override
  State<AnimationStatusBuilder> createState() => _AnimationStatusBuilderState();
}

class _AnimationStatusBuilderState extends State<AnimationStatusBuilder> {
  void _onStatusChanged(AnimationStatus _) => setState(() {});

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onStatusChanged);
  }

  @override
  void didUpdateWidget(AnimationStatusBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.animation, widget.animation)) return;
    oldWidget.animation.removeStatusListener(_onStatusChanged);
    widget.animation.addStatusListener(_onStatusChanged);
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatusChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, widget.animation.status, widget.child);
}
