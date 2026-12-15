import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

part '_render_visibility_listener.dart';
part '_visibility_group.dart';

/// Detects when [child] comes into view or goes out of view.
///
/// Any overlap with the view and surrounding clips counts, even when only
/// part of the child is visible. Visibility is estimated from rectangular
/// bounds. Overlapping widgets and app lifecycle changes are not tracked.
///
/// See the [VisibilityListener guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/visibility_listener.md).
class VisibilityListener extends SingleChildRenderObjectWidget {
  /// Creates a visibility listener. Supply [onAppear], [onDisappear], or both.
  const new({required Widget child, this.onAppear, this.onDisappear, super.key})
    : assert(onAppear != null || onDisappear != null, 'Provide at least one visibility callback.'),
      super(child: child);

  /// Runs after the first frame in which the child is visible and each
  /// time it comes back into view. Replacing the callback does not replay it.
  final VoidCallback? onAppear;

  /// Runs after a visible child goes out of view while still mounted.
  /// Removing the widget does not trigger this callback.
  final VoidCallback? onDisappear;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderVisibilityListener(onAppear: onAppear, onDisappear: onDisappear);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    renderObject as _RenderVisibilityListener;
    renderObject
      ..onAppear = onAppear
      ..onDisappear = onDisappear;
  }
}
