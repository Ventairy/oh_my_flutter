/// Adapts time spans for use in an app's interface.
extension DurationExtension on Duration {
  /// Formats a countdown in the largest whole unit with a supplied callback.
  ///
  /// For example, 90 minutes gives [onHours] 1 if supplied, or [onMinutes] 90
  /// if hours are omitted. Fractions of a second round up before selecting
  /// the unit, so a positive duration always shows at least one second.
  ///
  /// Zero and negative durations call [onZero] or, if omitted, [onSeconds]
  /// with zero. Each callback can return any value of type [T].
  ///
  /// See the [duration guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/extensions/duration.md).
  T timeRemaining<T>({
    required T Function(int count) onSeconds,
    T Function(int count)? onDays,
    T Function(int count)? onHours,
    T Function(int count)? onMinutes,
    T Function()? onZero,
  }) {
    if (this <= Duration.zero) return onZero == null ? onSeconds(0) : onZero();

    final rounded = Duration(seconds: (inMicroseconds - 1) ~/ Duration.microsecondsPerSecond + 1);
    if (onDays != null && rounded.inDays > 0) return onDays(rounded.inDays);
    if (onHours != null && rounded.inHours > 0) return onHours(rounded.inHours);
    if (onMinutes != null && rounded.inMinutes > 0) return onMinutes(rounded.inMinutes);
    return onSeconds(rounded.inSeconds);
  }
}
