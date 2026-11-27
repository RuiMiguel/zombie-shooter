import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';

void main() {
  group('Zombie', () {
    test('chases the target at Zombie.speed', () {
      final zombie = Zombie(x: 10, z: 0)..chase(0, 0, 1);
      expect(zombie.x, closeTo(10 - Zombie.speed, 1e-9));
      expect(zombie.z, 0);
    });

    test('moves diagonally at the same speed', () {
      final zombie = Zombie(x: 3, z: 4)..chase(0, 0, 1);
      expect(zombie.x, closeTo(3 - Zombie.speed * 0.6, 1e-9));
      expect(zombie.z, closeTo(4 - Zombie.speed * 0.8, 1e-9));
    });

    test('stops on the target instead of overshooting', () {
      final zombie = Zombie(x: 1, z: 0)..chase(0, 0, 10);
      expect(zombie.x, 0);
      expect(zombie.z, 0);
    });

    test('does not move when already on the target', () {
      final zombie = Zombie(x: 2, z: 2)..chase(2, 2, 1);
      expect(zombie.x, 2);
      expect(zombie.z, 2);
    });
  });
}
