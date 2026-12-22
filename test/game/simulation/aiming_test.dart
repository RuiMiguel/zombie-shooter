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
}
