import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// A [Component] that spins the [Node] it is attached to around the Y axis.
///
/// Components are the engine's way to give a node behavior. The engine calls
/// [update] once per frame while the component is attached to a node in a live
/// scene, passing the seconds since the previous frame. Multiplying speed by
/// that delta keeps the motion the same on 60 Hz and 120 Hz displays.
///
/// Set [enabled] to `false` to stop [update] being called (for example when
/// the user asked the OS to reduce motion).
class SpinningCube extends Component {
  new({this.radiansPerSecond = math.pi});

  final double radiansPerSecond;

  double _angle = 0;

  @override
  void update(double deltaSeconds) {
    _angle += radiansPerSecond * deltaSeconds;
    // `node.rotation` returns a copy, so assign a new value through the setter.
    node.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), _angle);
  }
}
