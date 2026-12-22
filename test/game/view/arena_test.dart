import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/simulation/simulation.dart';
import 'package:zombie_shooter/game/view/arena.dart';

void main() {
  group('arenaCameraHeightFor', () {
    final fov = buildArenaCamera().fovRadiansY;

    double widthShown(double height, double aspect) =>
        2 * height * math.tan(fov / 2) * aspect;

    test('a wide screen keeps the default height', () {
      expect(arenaCameraHeightFor(16 / 9, fovRadiansY: fov), arenaCameraHeight);
    });

    test('a narrow screen rises until the minimum width fits', () {
      const phone = 360 / 780;
      final height = arenaCameraHeightFor(phone, fovRadiansY: fov);
      expect(height, greaterThan(arenaCameraHeight));
      expect(widthShown(height, phone), closeTo(arenaMinVisibleWidth, 1e-9));
    });

    test('a nonsense aspect ratio keeps the default', () {
      for (final aspect in [0.0, -1.0, double.nan, double.infinity]) {
        expect(
          arenaCameraHeightFor(aspect, fovRadiansY: fov),
          arenaCameraHeight,
        );
      }
    });
  });

  group('fitArenaCamera', () {
    test('moves the camera up for a portrait view, keeping the lean', () {
      final camera = buildArenaCamera();
      fitArenaCamera(camera, const Size(360, 780));
      expect(camera.position.y, greaterThan(arenaCameraHeight));
      expect(camera.position, arenaCameraPosition(camera.position.y));
    });

    test('puts it back for a landscape view', () {
      final camera = buildArenaCamera();
      fitArenaCamera(camera, const Size(360, 780));
      fitArenaCamera(camera, const Size(1280, 720));
      expect(camera.position.y, arenaCameraHeight);
    });

    test('ignores a view with no size', () {
      final camera = buildArenaCamera();
      fitArenaCamera(camera, Size.zero);
      expect(camera.position.y, arenaCameraHeight);
    });
  });

  group('buildArenaCamera', () {
    test('leans back from above the center, looking at the origin', () {
      final camera = buildArenaCamera();
      expect(camera.position, arenaCameraPosition(arenaCameraHeight));
      expect(camera.position.x, 0);
      expect(camera.position.y, arenaCameraHeight);
      expect(camera.position.z, lessThan(0));
      expect(camera.target, Vector3.zero());
    });

    test('uses +Z as up so the view direction is never parallel to up', () {
      final camera = buildArenaCamera();
      final view = (camera.target - camera.position).normalized();
      expect(camera.up, Vector3(0, 0, 1));
      expect(
        view.cross(camera.up).length,
        closeTo(math.cos(arenaCameraTilt), 1e-6),
      );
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
      expect(point!.x, closeTo(0, 1e-3));
      expect(point.z, closeTo(0, 1e-3));
    });

    test('maps the right of the screen to +X', () {
      final point = screenToGround(camera, const Offset(600, 300), size);
      expect(point!.x, greaterThan(1));
      expect(point.z, closeTo(0, 1e-3));
    });

    test('maps the top of the screen to +Z', () {
      final point = screenToGround(camera, const Offset(400, 100), size);
      expect(point!.z, greaterThan(1));
      expect(point.x, closeTo(0, 1e-3));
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

    test('can be told not to cast shadows', () {
      expect(buildArenaLight(castsShadow: false).castsShadow, isFalse);
    });
  });

  group('buildPlayerLight', () {
    test('has a finite range', () {
      expect(buildPlayerLight().range, greaterThan(0));
    });
  });
}
