import 'dart:math' as math;
import 'dart:ui';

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

  group('screenToGround', () {
    const size = Size(800, 600);
    final camera = buildArenaCamera();

    test('maps the screen center to the world origin', () {
      final point = screenToGround(camera, const Offset(400, 300), size);
      expect(point!.x, closeTo(0, 1e-6));
      expect(point.z, closeTo(0, 1e-6));
    });

    test('maps the right of the screen to +X', () {
      final point = screenToGround(camera, const Offset(600, 300), size);
      expect(point!.x, greaterThan(1));
      expect(point.z, closeTo(0, 1e-6));
    });

    test('maps the top of the screen to +Z', () {
      final point = screenToGround(camera, const Offset(400, 100), size);
      expect(point!.z, greaterThan(1));
      expect(point.x, closeTo(0, 1e-6));
    });

    test('maps the left and bottom to -X and -Z', () {
      final point = screenToGround(camera, const Offset(200, 500), size);
      expect(point!.x, lessThan(-1));
      expect(point.z, lessThan(-1));
    });
  });

  group('buildArenaLight', () {
    test('travels mostly downward', () {
      final light = buildArenaLight();
      expect(light.direction.normalized().y, lessThan(-0.8));
    });

    test('casts shadows', () {
      expect(buildArenaLight().castsShadow, isTrue);
    });
  });

  group('buildPlayerLight', () {
    test('has a finite range', () {
      expect(buildPlayerLight().range, greaterThan(0));
    });
  });
}
