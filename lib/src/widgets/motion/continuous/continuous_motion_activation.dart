part of '../motion.dart';

/// Chooses what starts and stops a [Motion.continuous] effect.
///
/// Omit the activation to play automatically while mounted.
///
/// See the [Motion guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/motion.md#choose-how-movement-ends).
@immutable
final class ContinuousMotionActivation {
  /// Runs while [active] is true and releases when it becomes false.
  const new when(bool active) : _active = active, _controller = null;

  /// Follows [controller], including its state before the child was mounted.
  const new controlled(ContinuousMotionController controller) : _controller = controller, _active = false;

  final bool _active;
  final ContinuousMotionController? _controller;

  bool get _isActive => _controller?.isActive ?? _active;
}
