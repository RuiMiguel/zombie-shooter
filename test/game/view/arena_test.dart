import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/simulation/simulation.dart';
import 'package:zombie_shooter/game/view/arena.dart';

void main() {
  group('buildArenaCamera', () {
    test('hovers directly above the arena center, looking at the origin', () {
      final camera = buildArenaCamera();
      expect(camera.position, Vector3(0, arenaCameraHeight, 0));
      expect(camera.target, Vector3.zero());
    });

    test('uses +Z as up so the view direction is never parallel to up', () {
      final camera = buildArenaCamera();
      final view = (camera.target - camera.position).normalized();
      expect(camera.up, Vector3(0, 0, 1));
      expect(view.cross(camera.up).length, closeTo(1, 1e-9));
    });

    test('shows most of the arena top to bottom', () {
      final camera = buildArenaCamera();
      final visibleGround =
          2 * arenaCameraHeight * math.tan(camera.fovRadiansY / 2);
      expect(visibleGround, greaterThan(arenaSize * 0.75));
    });
  });

  group('buildArenaLight', () {
    test('travels mostly downward', () {
      final light = buildArenaLight();
      expect(light.direction.normalized().y, lessThan(-0.8));
    });

    test('does not cast shadows', () {
      expect(buildArenaLight().castsShadow, isFalse);
    });
  });
}
