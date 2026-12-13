part of 'swap.dart';

/// Renders one side of a swap. Only particle effects need a prepared surface.
final class _SwapLayer {
  new({
    required this.application,
    required this.progress,
    required ValueChanged<bool> Function() prepare,
    this.entering = false,
  }) {
    if (EffectRenderer.needsCapture(application)) {
      _capture = (key: GlobalKey(), progress: ProxyAnimation(progress), ready: prepare());
    }
  }

  final _SwapApplication application;
  final Animation<double> progress;
  final bool entering;
  ({GlobalKey key, ProxyAnimation progress, ValueChanged<bool> ready})? _capture;

  static Widget excludeInteraction({required Widget child, Key? key}) => IgnorePointer(
    key: key,
    child: ExcludeFocus(child: ExcludeSemantics(child: child)),
  );

  Widget wrap(Widget child) {
    final capture = _capture;
    final rendered = EffectRenderer.build(
      effect: application,
      progress: capture?.progress ?? progress,
      capture: capture != null,
      hideUntilStarted: entering,
      child: child,
    );
    if (capture == null) return rendered;
    return PreparedTransition(key: capture.key, onReady: capture.ready, child: rendered);
  }

  /// Keep the actual particle frame so a second capture cannot flash the
  /// original, unbroken child during an interruption.
  Widget? freezeParticles() {
    final capture = _capture;
    if (capture == null) return null;
    if (progress.status.isDismissed) {
      scheduleMicrotask(() => capture.ready(true));
      return null;
    }
    capture.progress.parent = null;
    return capture.key.currentWidget;
  }
}
