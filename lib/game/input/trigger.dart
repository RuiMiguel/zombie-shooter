import 'dart:ui' show Offset;

/// The on-screen shoot button's state.
class Trigger {
  /// How far the button has to be dragged, from 0 to 1, to set a direction.
  static const deadZone = 0.25;

  bool _held = false;
  bool _pulled = false;
  ({double x, double z})? _direction;

  /// Where the last drag points (+X right, +Z up, length 1), or null when the
  /// press has not been dragged: shoot the way the player faces.
  ({double x, double z})? get direction => _direction;

  void press() {
    _held = true;
    _pulled = true;
    _direction = null;
  }

  /// Drags the held button by ([x], [z]), each from -1 to 1. A drag back to
  /// the middle keeps the direction it had.
  void aimAt(double x, double z) {
    final length = Offset(x, z).distance;
    if (length < deadZone) return;
    _direction = (x: x / length, z: z / length);
  }

  void release() => _held = false;

  /// Whether to fire this frame. A press shorter than a frame still counts,
  /// once.
  bool consume() {
    final firing = _held || _pulled;
    _pulled = false;
    return firing;
  }
}
