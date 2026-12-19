part of '../motion.dart';

/// Checks configuration that Dart cannot assert in const constructors.
class _MotionDebugValidator {
  const new _();

  static bool validateEffects(List<MotionEffect> effects) {
    assert(effects.isNotEmpty, 'effects must not be empty.');
    for (final effect in effects) {
      assert(effect.delay >= Duration.zero, 'delay must not be negative.');
      assert(effect.duration > Duration.zero, 'duration must be positive.');
      if (effect case _DisintegrateMotionEffect(:final direction)) {
        assert(direction.isFinite, 'direction must be finite.');
      }
      if (effect case _MoveMotionEffect(:final begin, :final end)) {
        assert(begin.isFinite, 'begin must contain finite coordinates.');
        assert(end.isFinite, 'end must contain finite coordinates.');
      }
      if (effect case _ShakeMotionEffect(:final offset)) {
        assert(offset.isFinite, 'offset must contain finite coordinates.');
      }
      assert(_validateBounds(effect.bounds), 'Invalid effect bounds.');
    }
    return true;
  }

  static bool validateContinuous(ContinuousMotionEffect effect) {
    assert(effect.attack >= Duration.zero, 'attack must not be negative.');
    assert(effect.release >= Duration.zero, 'release must not be negative.');
    assert(effect.delay >= Duration.zero, 'delay must not be negative.');
    if (effect is _PeriodicEffect) {
      assert(effect.period > Duration.zero, 'period must be positive.');
    }
    return _validateBounds(effect.bounds);
  }

  static bool _validateBounds(EffectBounds? bounds) {
    if (bounds != null) {
      assert(
        bounds.minimumOffset.isFinite,
        'minimumOffset must contain finite coordinates.',
      );
      assert(
        bounds.maximumOffset.isFinite,
        'maximumOffset must contain finite coordinates.',
      );
      assert(
        bounds.minimumOffset.dx <= bounds.maximumOffset.dx && bounds.minimumOffset.dy <= bounds.maximumOffset.dy,
        'minimumOffset must not exceed maximumOffset.',
      );
    }
    return true;
  }

  static bool validateTextInput(TextMotion textMotion) {
    assert(textMotion.stagger >= Duration.zero, 'stagger must not be negative.');
    assert(
      textMotion.child.data != null,
      'child must be created with Text.new; Text.rich is not supported.',
    );
    return validateEffects(
      textMotion.effect == null ? textMotion.effects! : <MotionEffect>[textMotion.effect!],
    );
  }
}
