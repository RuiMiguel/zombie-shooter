import 'dart:math' as math;

/// Turns the raw time between frames into a safe simulation step.
///
/// Raw frame deltas can be zero, negative (clock hiccups) or enormous (the app
/// was paused or backgrounded). Feeding those straight into the simulation
/// makes things teleport or vanish, so every frame goes through [advance].
class FrameClock {
  /// The longest step the simulation ever takes, in seconds.
  static const maxStep = 0.1;

  bool _dropNext = false;

  /// Call when the game resumes after a pause. The next frame's delta spans the
  /// whole pause, so [advance] discards it.
  void markResumed() => _dropNext = true;

  /// Returns the seconds the simulation should advance for a frame that took
  /// [rawDelta] seconds, or 0 when the frame should be skipped.
  double advance(double rawDelta) {
    if (_dropNext) {
      _dropNext = false;
      return 0;
    }
    if (rawDelta <= 0) return 0;
    return math.min(rawDelta, maxStep);
  }
}
