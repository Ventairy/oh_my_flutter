part of 'morph.dart';

/// Chooses how a shared element appears while moving between matching widgets.
///
/// Set [Morph.flight] to configure the visual shown during a transition.
/// The departing endpoint supplies the configuration for that direction.
///
/// See the [Morph guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/morph.md)
/// for automatic and custom transitions.
sealed class MorphFlightConfig {
  const new _();

  /// Animates supported widgets automatically and configures child replacement.
  ///
  /// [childSwitchAt] is the curved flight progress at which source content is
  /// replaced by destination content. It defaults to 0.5 and must be between
  /// 0 and 1, inclusive. It is not a fraction of elapsed time unless the flight
  /// uses a linear curve.
  ///
  /// [childTransition] can animate changing text, generic children, and ordinary
  /// content inside supported widgets. Its animation moves from 1 to 0 for
  /// departing content and from 0 to 1 for arriving content. When omitted,
  /// content switches immediately. Nested Morphs animate independently.
  const factory auto({
    double childSwitchAt,
    Widget Function(Widget child, Animation<double> animation)? childTransition,
  }) = _MorphAutoFlightConfiguration;

  /// Blends both complete widgets with [effect] as they move and resize.
  ///
  /// Use this at both endpoints. The departing widget chooses the effect.
  /// The blend follows the flight's curved progress, including interactive
  /// reversals. The effect's own duration and curve do not apply.
  ///
  /// Both widgets appear together. Use distinct global keys or register
  /// sensitive subtrees with [MorphDescendant].
  const factory swap({required SwapEffect effect}) = _MorphSwapFlightConfiguration;

  /// Uses [delegate] to capture, interpolate, and build the shared visual.
  ///
  /// Use the same delegate runtime type and the same endpoint property type at
  /// both endpoints. The departing delegate controls the transition, including
  /// any child replacement effects.
  const factory custom(
    MorphFlightDelegate<Object?> delegate,
  ) = _MorphCustomFlightConfiguration;
}
