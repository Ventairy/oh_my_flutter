part of '../motion/motion.dart';

/// Paints a single externally timed effect for Motion and Swap.
abstract final class EffectRenderer {
  static final _disintegrationEffects = Expando<bool>();

  static bool _usesDisintegration(List<MotionEffect> effects) {
    // Validate every effect in debug builds, including later particle stages.
    var found = false;
    for (final effect in effects) {
      if (!_usesParticles(effect)) continue;
      if (!kDebugMode) return true;
      found = true;
    }
    return found;
  }

  static bool _usesParticles(MotionEffect effect) {
    final cached = _disintegrationEffects[effect];
    if (!kDebugMode && cached != null) return cached;

    final transform = EffectTransform._();
    effect.apply(effect.curve.transform(0), transform);
    assert(
      _validateOperationTopology(effect, transform._operationCount),
      'Rendering operation order must remain constant.',
    );
    return _disintegrationEffects[effect] = transform._hasDisintegration;
  }

  static bool _validateOperationTopology(MotionEffect effect, int expected) {
    final transform = EffectTransform._();
    for (var index = 0; index <= _EffectGeometry.sampleCount; index++) {
      transform._reset();
      effect.apply(effect.curve.transform(index / _EffectGeometry.sampleCount), transform);
      assert(transform._operationCount == expected, 'Disintegration calls must not depend on progress.');
    }
    return true;
  }

  /// Whether the child must be captured before starting playback.
  static bool needsCapture(MotionEffect effect) {
    assert(_MotionDebugValidator.validateEffects([effect]), 'Invalid effect configuration.');
    return _usesParticles(effect);
  }

  /// Keeps the same renderer when motion has settled.
  static Widget resting(Widget child) => _MotionTransition(applications: const [], child: child);

  /// Displays the child at the externally supplied progress.
  static Widget build({
    required MotionEffect effect,
    required Animation<double> progress,
    required Widget child,
    bool? capture,
    bool hideUntilStarted = false,
  }) {
    if (capture ?? needsCapture(effect)) {
      return _MotionDisintegrationHost(
        key: const ValueKey(true),
        effects: [effect],
        hideUntilStarted: hideUntilStarted,
        progress: progress,
        controller: null,
        startup: .hold,
        interactive: true,
        presentation: .replace,
        child: child,
      );
    }
    return _MotionTransition(applications: [(effect: effect, animation: progress)], child: child);
  }
}
