import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/view/spinning_cube.dart';

/// Where a unit vector along X ends up after rotating [angle] around Y.
///
/// Comparing against vector_math's own rotation avoids hardcoding its sign
/// convention while still proving the node turns by the expected angle.
Vector3 expectedAfter(double angle) =>
    Quaternion.axisAngle(Vector3(0, 1, 0), angle).rotated(Vector3(1, 0, 0));

Vector3 actualOf(Node node) => node.rotation.rotated(Vector3(1, 0, 0));

void main() {
  group('SpinningCube', () {
    late Node node;
    late SpinningCube cube;

    setUp(() {
      node = Node();
      cube = SpinningCube();
      node.addComponent(cube);
    });

    test('rotates the node around Y by speed times delta', () {
      cube.update(0.5); // default speed is pi rad/s, so a quarter turn
      final expected = expectedAfter(math.pi / 2);
      expect(actualOf(node).x, closeTo(expected.x, 1e-6));
      expect(actualOf(node).z, closeTo(expected.z, 1e-6));
    });

    test('accumulates the angle across updates', () {
      cube
        ..update(0.25)
        ..update(0.25);
      final expected = expectedAfter(math.pi / 2);
      expect(actualOf(node).z, closeTo(expected.z, 1e-6));
    });

    test('uses a custom speed', () {
      final fast = SpinningCube(radiansPerSecond: math.pi * 2);
      final other = Node()..addComponent(fast);
      fast.update(0.25); // 2 * pi * 0.25 = a quarter turn
      final expected = expectedAfter(math.pi / 2);
      expect(actualOf(other).z, closeTo(expected.z, 1e-6));
    });

    test('leaves the node unrotated before the first update', () {
      expect(actualOf(node).x, closeTo(1, 1e-6));
      expect(actualOf(node).z, closeTo(0, 1e-6));
    });
  });
}
