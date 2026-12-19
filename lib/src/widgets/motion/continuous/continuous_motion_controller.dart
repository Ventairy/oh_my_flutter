part of '../motion.dart';

/// Starts and stops continuous movement across one or more widgets.
///
/// Attach with [ContinuousMotionActivation.controlled]. Each widget uses its
/// own effect timings. Dispose the controller when its owner is removed.
///
/// See the [Motion guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/widgets/motion.md#start-stop-and-reinforce-movement).
final class ContinuousMotionController extends ChangeNotifier {
  /// Creates a controller that stays idle until started unless [active] is true.
  new({bool active = false}) : _command = active ? .start : .stop;

  _ContinuousMotionCommand _command;

  /// Whether attached and future widgets should keep moving indefinitely.
  ///
  /// This is false during a temporary attack or release.
  bool get isActive => _command.isSustained;

  /// Rises to full weight and stays there, preserving movement in progress.
  void start() {
    if (isActive) return;
    _command = .start;
    notifyListeners();
  }

  /// Rises from the current weight and releases as soon as it reaches one.
  ///
  /// Replaces sustained activation. Repeated calls keep the current rhythm.
  /// Widgets attached later stay idle.
  void attack() {
    _command = .attack;
    notifyListeners();
  }

  /// Releases from the current weight, or skips the release if [immediately].
  void stop({bool immediately = false}) {
    _command = immediately ? .reset : .stop;
    notifyListeners();
  }
}
