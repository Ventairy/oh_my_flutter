part of '../motion/motion.dart';

/// Collects the visual operations for a single child at its current animation progress.
///
/// Effects compose operations in declaration order. Effects must not retain an
/// instance after applying their operations.
final class EffectTransform {
  new _();

  /// Default desired size of a disintegrating piece in logical source pixels.
  static const defaultParticleSize = 2.2;

  // A breakup freezes all preceding transforms. Only particle effects need
  // this alternating sequence of transform, breakup, transform, ...
  List<_MotionVisualOperation>? _operations;
  int _operationCount = 0;

  double _blurSigma = 0;
  bool _callsBlur = false;
  double _opacity = 1;
  double _scale = 1;
  double _rotationDegrees = 0;
  double _cosine = 1;
  double _sine = 0;
  double _translationX = 0;
  double _translationY = 0;

  /// Multiplies the current opacity by [opacity].
  void fade(double opacity) {
    _opacity *= opacity;
  }

  /// Blur the visible child.
  ///
  /// Set [sigma] in logical pixels, from zero for sharp content to larger
  /// values for softer edges. It must be finite and non-negative. Blur softens
  /// the current visual state. A later scale also scales the softened edges.
  /// Disintegration breaks up the blurred appearance at the start of breakup.
  /// To soften the moving particles, apply blur after [disintegrate].
  ///
  /// Consecutive blur calls add their variances, so `blur(3)` followed by
  /// `blur(4)` produces the same result as `blur(5)`.
  ///
  /// See the [Motion guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/motion.md)
  /// for an example of bringing content into focus as it appears.
  void blur(double sigma) {
    assert(sigma.isFinite && sigma >= 0, 'sigma must be finite and non-negative.');
    _callsBlur = true;
    _blurSigma = _EffectBlur.combine(_blurSigma, sigma);
  }

  /// Applies a logical-pixel translation after earlier operations.
  void translate({required double x, required double y}) {
    _translationX += x;
    _translationY += y;
  }

  /// Applies a uniform scale after earlier operations.
  ///
  /// Earlier translations are scaled as well, matching nested Flutter
  /// transforms where later effects wrap earlier effects.
  void scale(double scale) {
    _translationX *= scale;
    _translationY *= scale;
    _scale *= scale;
    if (_blurSigma > 0) _blurSigma *= scale.abs();
  }

  /// Rotates around the child's center by [degrees] after earlier operations.
  ///
  /// Positive degrees rotate clockwise on screen. Earlier translations rotate
  /// with the child, matching the order of nested Flutter transforms.
  void rotate(double degrees) {
    final normalizedDegrees = degrees % 360;
    if (normalizedDegrees == 0) {
      _rotationDegrees += degrees;
      return;
    }
    final radians = normalizedDegrees * math.pi / 180;
    final cosine = math.cos(radians);
    final sine = math.sin(radians);
    final translationX = _translationX;
    _translationX = cosine * translationX - sine * _translationY;
    _translationY = sine * translationX + cosine * _translationY;
    final previousCosine = _cosine;
    _cosine = cosine * previousCosine - sine * _sine;
    _sine = sine * previousCosine + cosine * _sine;
    _rotationDegrees += degrees;
  }

  /// Breaks the current content into shrinking, fading pieces.
  ///
  /// [progress] is clamped to zero through one. [direction] is normalized;
  /// zero disables all movement.
  /// Keep the number/order of disintegration calls constant
  /// throughout playback. Delay breakup by changing progress rather than
  /// conditionally calling this method. Later operations affect the pieces.
  void disintegrate({required double progress, required Offset direction}) {
    assert(progress.isFinite, 'progress must be finite.');
    assert(direction.isFinite, 'direction must be finite.');
    _recordTransform();
    final operation = _nextOperation(.disintegrate);
    final largest = math.max(direction.dx.abs(), direction.dy.abs());
    final x = largest == 0 ? 0.0 : direction.dx / largest;
    final y = largest == 0 ? 0.0 : direction.dy / largest;
    final length = math.sqrt(x * x + y * y);
    operation
      ..loopPhase = null
      ..progress = progress.clamp(0.0, 1.0)
      ..directionX = length == 0 ? 0 : x / length
      ..directionY = length == 0 ? 0 : y / length;
    _resetTransform();
  }

  _MotionVisualOperation _nextOperation(_MotionVisualOperationKind kind) {
    final operations = _operations ??= [];
    if (_operationCount == operations.length) operations.add(_MotionVisualOperation(kind));
    final operation = operations[_operationCount++];
    assert(operation.kind == kind, 'Rendering operation order must remain constant.');
    return operation;
  }

  void _recordTransform() {
    _nextOperation(.transform)
      ..blurSigma = _blurSigma
      ..callsBlur = _callsBlur
      ..opacity = _opacity
      ..scale = _scale
      ..cosine = _cosine
      ..sine = _sine
      ..x = _translationX
      ..y = _translationY;
  }

  void _finishOperations() {
    if (_operationCount != 0) _recordTransform();
  }

  bool get _hasDisintegration => _operationCount != 0;

  // Native rendering accepts one breakup with a transform on either side.
  bool get _hasSingleBreakup => _operationCount == 3;
  _MotionVisualOperation get _beforeBreakup => _operations![0];
  _MotionVisualOperation get _breakup => _operations![1];
  _MotionVisualOperation get _afterBreakup => _operations![2];

  bool get _hasBlurBeforeBreakup {
    for (var index = 0; index < _operationCount; index += 2) {
      if (_operations![index].callsBlur) return true;
    }
    return false;
  }

  double get _recordedBlurSigma {
    var sigma = 0.0;
    for (var index = 0; index < _operationCount; index += 2) {
      final operation = _operations![index];
      sigma = _EffectBlur.combine(sigma * operation.scale.abs(), operation.blurSigma);
    }
    return sigma;
  }

  double get _previewBlurSigma {
    if (!_hasDisintegration) return _blurSigma;
    return _recordedBlurSigma;
  }

  // Replay operations in declaration order, reusing the same storage each frame.
  void _apply(List<_MotionApplication> applications) {
    _reset();
    for (var index = 0; index < applications.length; index++) {
      final application = applications[index];
      application.effect.apply(application.animation.value, this);
    }
  }

  void _reset() {
    _operationCount = 0;
    _resetTransform();
  }

  void _resetTransform() {
    _blurSigma = 0;
    _callsBlur = false;
    _opacity = 1;
    _scale = 1;
    _rotationDegrees = 0;
    _cosine = 1;
    _sine = 0;
    _translationX = 0;
    _translationY = 0;
  }
}
