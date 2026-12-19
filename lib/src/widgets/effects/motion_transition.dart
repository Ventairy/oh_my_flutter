part of '../motion/motion.dart';

/// Applies shared motion effects to one widget subtree.
class _MotionTransition extends SingleChildRenderObjectWidget {
  const new({
    required this.applications,
    required super.child,
  }) : continuous = null;

  const new continuous({required _ContinuousApplication this.continuous, required super.child})
    : applications = const [];

  final _ContinuousApplication? continuous;

  final List<_MotionApplication> applications;

  @override
  _RenderMotionTransition createRenderObject(BuildContext context) {
    return _RenderMotionTransition(applications: applications, continuous: continuous);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMotionTransition renderObject,
  ) {
    renderObject.update(applications: applications, continuous: continuous);
  }
}
