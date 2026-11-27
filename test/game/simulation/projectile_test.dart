import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';

void main() {
  group('Projectile', () {
    late Projectile projectile;

    setUp(() {
      projectile = Projectile(x: 1, z: 2, velocityX: 10, velocityZ: -4);
    });

    test('starts new', () {
      expect(projectile.age, 0);
      expect(projectile.isExpired, isFalse);
    });

    test('advances by velocity times delta', () {
      projectile.advance(0.5);
      expect(projectile.x, closeTo(6, 1e-9));
      expect(projectile.z, closeTo(0, 1e-9));
      expect(projectile.age, 0.5);
    });

    test('expires when its lifetime has passed', () {
      projectile.advance(Projectile.lifetime - 0.01);
      expect(projectile.isExpired, isFalse);
      projectile.advance(0.01);
      expect(projectile.isExpired, isTrue);
    });

    test('is outside once past the limit on either axis', () {
      expect(projectile.isOutside(15), isFalse);
      expect(
        Projectile(x: 16, z: 0, velocityX: 0, velocityZ: 0).isOutside(15),
        isTrue,
      );
      expect(
        Projectile(x: 0, z: -16, velocityX: 0, velocityZ: 0).isOutside(15),
        isTrue,
      );
    });
  });
}
