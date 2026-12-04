import 'package:flutter/foundation.dart';

/// Counts frames and works out frames per second twice a second, for the HUD.
class FpsCounter {
  /// The last measured frames per second, 0 before the first measurement.
  final ValueNotifier<int> fps = ValueNotifier(0);

  static const _window = 0.5;
  double _time = 0;
  int _frames = 0;

  /// Call once per frame with the seconds since the previous one.
  void tick(double deltaSeconds) {
    _frames++;
    _time += deltaSeconds;
    if (_time < _window) return;
    fps.value = (_frames / _time).round();
    _time = 0;
    _frames = 0;
  }
}
