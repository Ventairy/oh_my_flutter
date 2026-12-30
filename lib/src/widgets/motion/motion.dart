import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data' show Uint16List, Uint32List;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../async/async_join/async_join.dart';
import '../../rendering/resting_paint_transform.dart';
import '../effects/blur_resampling_budget.dart';
import '../effects/resampled_effect_blur.dart';
import '../transition_preparation/linear_transition_progress.dart';
import '../transition_preparation/transition_preparation_scope.dart';
import 'internals/disintegration/motion_particle_abi_stub.dart'
    if (dart.library.ffi) 'internals/disintegration/motion_particle_abi_native.dart';
import 'internals/motion_platform_stub.dart' if (dart.library.io) 'dart:io' show Platform;
import 'internals/motion_shader_preparation.dart';

part '../effects/driven_effect.dart';
part '../effects/effect_blur.dart';
part '../effects/effect_bounds.dart';
part '../effects/effect_geometry.dart';
part '../effects/effect_renderer.dart';
part '../effects/effect_transform.dart';
part '../effects/motion_transition.dart';
part '../effects/render_motion_transition.dart';
part 'continuous/continuous_motion_activation.dart';
part 'continuous/continuous_motion_controller.dart';
part 'continuous/continuous_motion_effect.dart';
part 'continuous/continuous_motion_effect_delegate.dart';
part 'continuous/continuous_motion_progress.dart';
part 'continuous/effects/custom_continuous_effect.dart';
part 'continuous/effects/floating.dart';
part 'continuous/effects/periodic_effect.dart';
part 'continuous/effects/pulse_fade.dart';
part 'continuous/effects/rotate.dart';
part 'continuous/effects/shake.dart';
part 'effects/custom_timed_effect.dart';
part 'effects/disintegrate_motion_effect.dart';
part 'effects/fade_in_motion_effect.dart';
part 'effects/move_motion_effect.dart';
part 'effects/pop_motion_effect.dart';
part 'effects/rotate_motion_effect.dart';
part 'effects/scale_in_motion_effect.dart';
part 'effects/scale_out_motion_effect.dart';
part 'effects/shake_motion_effect.dart';
part 'internals/continuous/continuous_motion_command.dart';
part 'internals/continuous/continuous_motion_host.dart';
part 'internals/continuous/continuous_motion_timeline.dart';
part 'internals/disintegration/motion_disintegration_bounds.dart';
part 'internals/disintegration/motion_disintegration_frame.dart';
part 'internals/disintegration/motion_disintegration_host.dart';
part 'internals/disintegration/motion_disintegration_parameters.dart';
part 'internals/disintegration/motion_disintegration_shaders.dart';
part 'internals/disintegration/motion_disintegration_source.dart';
part 'internals/disintegration/motion_disintegration_table.dart';
part 'internals/disintegration/motion_gaussian_viewport.dart';
part 'internals/disintegration/motion_particle_atlas.dart';
part 'internals/disintegration/motion_particle_blur.dart';
part 'internals/disintegration/motion_particle_blurred_source.dart';
part 'internals/disintegration/motion_particle_fragment.dart';
part 'internals/disintegration/motion_particle_painter.dart';
part 'internals/disintegration/motion_particle_raster.dart';
part 'internals/disintegration/motion_particle_stage.dart';
part 'internals/disintegration/motion_texture_readiness.dart';
part 'internals/disintegration/motion_visual_operation.dart';
part 'internals/disintegration/motion_visual_operation_kind.dart';
part 'internals/disintegration/render_motion_particle_blur.dart';
part 'internals/motion_debug_validator.dart';
part 'internals/motion_types.dart';
part 'internals/playback/motion_animation.dart';
part 'internals/playback/motion_animation_group.dart';
part 'internals/playback/motion_animation_host.dart';
part 'internals/playback/motion_schedule_entry.dart';
part 'internals/playback/motion_scheduler.dart';
part 'internals/playback/motion_track.dart';
part 'internals/playback/motion_track_status.dart';
part 'internals/text/glyph_atlas.dart';
part 'internals/text/glyph_atlas_painter.dart';
part 'internals/text/glyph_timeline.dart';
part 'internals/text/motion_packed_fine_family.dart';
part 'internals/text/motion_packed_text_blur.dart';
part 'internals/text/motion_packed_text_shelf.dart';
part 'internals/text/motion_shader_text_blur.dart';
part 'internals/text/motion_sparse_text_blur.dart';
part 'internals/text/motion_vertex_glyph_batch.dart';
part 'internals/text/optimized_text_motion.dart';
part 'internals/text/render_optimized_text_motion.dart';
part 'internals/text/text_motion_effect.dart';
part 'internals/text/text_motion_transition.dart';
part 'motion_controller.dart';
part 'motion_effect.dart';
part 'motion_effect_delegate.dart';
part 'motion_playback.dart';
part 'motion_render_presentation.dart';
part 'motion_startup.dart';
part 'text_motion.dart';

/// Adds movement to a widget while preserving its layout.
///
/// Choose a [MotionEffect] for a timed animation, or [Motion.continuous]
/// for movement that lasts while a condition holds. Use [Motion.list] to
/// combine timed effects. Both modes respect reduced motion and [TickerMode].
///
/// ```dart
/// Motion.continuous(
///   effect: const .floating(
///     delay: Duration(milliseconds: 300),
///   ),
///   child: const Icon(Icons.cloud),
/// )
/// ```
///
/// See the [Motion guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/motion.md)
/// for effects, playback, controllers, and reduced-motion behavior.
class Motion extends StatelessWidget {
  /// Creates a widget that applies one [effect] to [child].
  const new({
    required MotionEffect this.effect,
    required this.child,
    this.controller,
    this.startup = MotionStartup.play,
    this.interactive = false,
    this.renderPresentation = MotionRenderPresentation.replace,
    super.key,
  }) : continuousEffect = null,
       _activation = null,
       effects = null,
       progress = null;

  /// Creates a widget that applies [effects] concurrently to [child].
  ///
  /// Each effect has independent delay, duration, curve, and playback values.
  /// The first effect is applied first and each following effect composes
  /// around the result. The list must contain at least one effect and must not
  /// be mutated after being passed to this constructor.
  const new list({
    required List<MotionEffect> this.effects,
    required this.child,
    this.controller,
    this.startup = MotionStartup.play,
    this.interactive = false,
    this.renderPresentation = MotionRenderPresentation.replace,
    super.key,
  }) : continuousEffect = null,
       _activation = null,
       effect = null,
       progress = null;

  /// Renders [effect] at the progress supplied by a gesture or transition.
  ///
  /// Supply values from zero to one. Drive a tween or curve on [progress]
  /// to control the visual. The parent owns timing and playback callbacks.
  const new driven({
    required MotionEffect this.effect,
    required Animation<double> this.progress,
    required this.child,
    super.key,
  }) : continuousEffect = null,
       _activation = null,
       effects = null,
       controller = null,
       startup = MotionStartup.hold,
       interactive = true,
       renderPresentation = MotionRenderPresentation.replace;

  /// Keeps [child] moving automatically, while a condition holds, or on command.
  ///
  /// Use `activation` to follow a boolean or a [ContinuousMotionController].
  /// The child remains interactive. Nest inside or around a timed [Motion]
  /// to combine movement with a timed transition.
  const new continuous({
    required ContinuousMotionEffect effect,
    required this.child,
    ContinuousMotionActivation this._activation = const ContinuousMotionActivation.when(true),
    super.key,
  }) : continuousEffect = effect,
       effect = null,
       effects = null,
       progress = null,
       controller = null,
       startup = MotionStartup.play,
       interactive = true,
       renderPresentation = MotionRenderPresentation.replace;

  /// Movement supplied to [Motion.continuous], or null for timed effects.
  final ContinuousMotionEffect? continuousEffect;
  final ContinuousMotionActivation? _activation;

  /// External effect progress, or null for automatic playback.
  final Animation<double>? progress;

  /// Timed effect from [Motion] or [Motion.driven], otherwise null.
  final MotionEffect? effect;

  /// Timed effects from [Motion.list], otherwise null.
  final List<MotionEffect>? effects;

  /// Controller used to replay this motion.
  ///
  /// [MotionStartup.play] plays automatically when mounted. When omitted,
  /// held or skipped motion cannot be played imperatively.
  final MotionController? controller;

  /// Behavior applied when this widget first mounts.
  ///
  /// This defaults to [MotionStartup.play]. Use [MotionStartup.hold] to show
  /// every effect at progress `0`, or [MotionStartup.skip] to show every
  /// effect at progress `1`, without playing or calling lifecycle callbacks.
  /// A later [MotionController.play] call starts normal playback.
  ///
  /// Changing this value after the widget has mounted has no effect. Use a new
  /// [key] to apply different startup behavior.
  final MotionStartup startup;

  /// Whether [child] accepts pointer interaction during the effect lifecycle.
  ///
  /// [Motion.continuous] and [Motion.driven] always accept interaction.
  /// For timed playback this defaults to false, so input is ignored while at
  /// least one effect is waiting or playing. Set this to true to keep the child
  /// interactive throughout the motion lifecycle. Interaction becomes enabled
  /// after every one-shot effect completes. Looping effects keep interaction
  /// disabled while playback remains active. Held and skipped motion is idle,
  /// so it remains interactive when this is false.
  final bool interactive;

  /// Widget receiving the motion treatment.
  final Widget child;

  /// Whether captured motion replaces the child or appears above its live content.
  final MotionRenderPresentation renderPresentation;

  @override
  Widget build(BuildContext context) {
    if (continuousEffect case final movement?) {
      assert(_MotionDebugValidator.validateContinuous(movement), 'Invalid continuous effect.');
      return _ContinuousMotionHost(
        effect: movement,
        activation: _activation!,
        child: child,
      );
    }
    if (progress case final animation?) {
      return EffectRenderer.build(
        effect: effect!,
        progress: animation,
        child: child,
      );
    }
    final resolvedEffects = effect == null ? List<MotionEffect>.of(effects!) : <MotionEffect>[effect!];
    if (EffectRenderer._usesDisintegration(resolvedEffects)) {
      return _MotionDisintegrationHost(
        key: const ValueKey(false),
        effects: resolvedEffects,
        controller: controller,
        startup: startup,
        interactive: interactive,
        presentation: renderPresentation,
        child: child,
      );
    }
    return _MotionAnimationHost(
      controller: controller,
      effects: resolvedEffects,
      startup: startup,
      interactive: interactive,
      transitionBuilder: (applications) => _MotionTransition(applications: applications, child: child),
    );
  }
}
