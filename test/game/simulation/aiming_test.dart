import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/simulation/aiming.dart';

void main() {
  group('groundHit', () {
    test('hits the ground straight below the origin', () {
      final hit = groundHit(
        Ray.originDirection(Vector3(2, 10, 3), Vector3(0, -1, 0)),
      );
      expect(hit, isNotNull);
      expect(hit!.x, closeTo(2, 1e-9));
      expect(hit.z, closeTo(3, 1e-9));
    });

    test('follows a slanted ray to the plane', () {
      // Drops 10 while moving 10 along X: lands 10 further along X.
      final hit = groundHit(
        Ray.originDirection(Vector3.zero()..y = 10, Vector3(1, -1, 0)),
      );
      expect(hit!.x, closeTo(10, 1e-9));
      expect(hit.z, closeTo(0, 1e-9));
    });

    test('returns null for a ray parallel to the ground', () {
      final hit = groundHit(
        Ray.originDirection(Vector3(0, 5, 0), Vector3(1, 0, 0)),
      );
      expect(hit, isNull);
    });

    test('returns null for a ray pointing away from the ground', () {
      final hit = groundHit(
        Ray.originDirection(Vector3(0, 5, 0), Vector3(0, 1, 0)),
      );
      expect(hit, isNull);
    });

    test('returns null for a ray below the ground pointing down', () {
      final hit = groundHit(
        Ray.originDirection(Vector3(0, -5, 0), Vector3(0, -1, 0)),
      );
      expect(hit, isNull);
    });

    test('hits at the origin when the ray starts on the ground', () {
      final hit = groundHit(
        Ray.originDirection(Vector3(4, 0, 6), Vector3(0, -1, 0)),
      );
      expect(hit!.x, closeTo(4, 1e-9));
      expect(hit.z, closeTo(6, 1e-9));
    });
  });

  group('nearestTarget', () {
    const origin = (x: 0.0, z: 0.0);

    test('returns null when there are no targets', () {
      expect(nearestTarget(origin, const [], range: 10), isNull);
    });

    test('picks the nearest target', () {
      final target = nearestTarget(origin, const [
        (x: 5.0, z: 0.0),
        (x: 2.0, z: 0.0),
        (x: 0.0, z: 9.0),
      ], range: 20);
      expect(target, (x: 2.0, z: 0.0));
    });

    test('ignores targets beyond the range', () {
      expect(
        nearestTarget(origin, const [(x: 11.0, z: 0.0)], range: 10),
        isNull,
      );
    });

    test('includes a target exactly at the range', () {
      expect(nearestTarget(origin, const [(x: 10.0, z: 0.0)], range: 10), (
        x: 10.0,
        z: 0.0,
      ));
    });

    test('breaks a tie in favor of the first target', () {
      const first = (x: 3.0, z: 0.0);
      const second = (x: 0.0, z: 3.0);
      expect(nearestTarget(origin, const [first, second], range: 10), first);
      expect(nearestTarget(origin, const [second, first], range: 10), second);
    });

    test('measures from the given point, not the origin', () {
      final target = nearestTarget(
        (x: 10.0, z: 10.0),
        const [(x: 0.0, z: 0.0), (x: 9.0, z: 10.0)],
        range: 5,
      );
      expect(target, (x: 9.0, z: 10.0));
    });
  });
}
