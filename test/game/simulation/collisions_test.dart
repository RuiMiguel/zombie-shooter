import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/collisions.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';
import 'package:zombie_shooter/game/simulation/wall.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';

Projectile bullet(double x, double z) =>
    Projectile(x: x, z: z, velocityX: 0, velocityZ: 0);

void main() {
  const wall = Wall(x: 0, z: 0, halfWidth: 2, halfDepth: 1);

  group('overlapOf', () {
    test('two circles apart do not overlap', () {
      expect(overlapOf(Zombie(x: 0, z: 0), Zombie(x: 5, z: 0)), isNull);
    });

    test('two circles overlap along the line between their centers', () {
      final overlap = overlapOf(Zombie(x: 0.6, z: 0), Zombie(x: 0, z: 0))!;
      expect(overlap.nx, closeTo(1, 1e-9));
      expect(overlap.nz, closeTo(0, 1e-9));
      expect(overlap.depth, closeTo(0.4, 1e-9));
    });

    test('two circles on the same spot still overlap, in some direction', () {
      final overlap = overlapOf(Zombie(x: 1, z: 1), Zombie(x: 1, z: 1))!;
      expect(math.sqrt(overlap.nx * overlap.nx + overlap.nz * overlap.nz), 1);
      expect(overlap.depth, closeTo(1, 1e-9));
    });

    test('a circle beside a wall is pushed away from its face', () {
      final overlap = overlapOf(Zombie(x: 2.3, z: 0), wall)!;
      expect(overlap.nx, 1);
      expect(overlap.nz, 0);
      expect(overlap.depth, closeTo(0.2, 1e-9));
    });

    test('a circle near a wall corner is pushed away from the corner', () {
      final overlap = overlapOf(Zombie(x: 2.2, z: 1.2), wall)!;
      expect(overlap.nx, closeTo(math.sqrt1_2, 1e-9));
      expect(overlap.nz, closeTo(math.sqrt1_2, 1e-9));
    });

    test('a circle too far from a wall does not touch it', () {
      expect(overlapOf(Zombie(x: 3, z: 0), wall), isNull);
      expect(overlapOf(Zombie(x: 2.4, z: 1.4), wall), isNull);
    });

    test('a circle centered inside leaves by the nearest face', () {
      // Nearest faces: right, left, top, bottom.
      final right = overlapOf(Zombie(x: 1.8, z: 0), wall)!;
      final left = overlapOf(Zombie(x: -1.8, z: 0), wall)!;
      final top = overlapOf(Zombie(x: 0, z: 0.8), wall)!;
      final bottom = overlapOf(Zombie(x: 0, z: -0.8), wall)!;
      expect((right.nx, right.nz), (1, 0));
      expect((left.nx, left.nz), (-1, 0));
      expect((top.nx, top.nz), (0, 1));
      expect((bottom.nx, bottom.nz), (0, -1));
      expect(right.depth, closeTo(0.5 + 0.2, 1e-9));
    });

    test('a wall first flips the normal', () {
      final overlap = overlapOf(wall, Zombie(x: 2.3, z: 0))!;
      expect(overlap.nx, -1);
      expect(overlapOf(wall, Zombie(x: 9, z: 0)), isNull);
    });

    test('two walls never collide', () {
      expect(overlapOf(wall, wall), isNull);
    });
  });

  group('Collisions', () {
    const collisions = Collisions();

    test('a bullet is used up by a wall and never reaches a zombie behind', () {
      final shot = bullet(2.1, 0);
      final behind = Zombie(x: 2.1, z: 0);
      collisions.resolve([shot, wall, behind]);
      expect(shot.isSpent, isTrue);
      expect(behind.isActive, isTrue);
    });

    test('a bullet hits only the deepest zombie it overlaps', () {
      final shot = bullet(0, 0);
      final near = Zombie(x: 0.2, z: 0);
      final far = Zombie(x: -0.5, z: 0);
      collisions.resolve([shot, near, far]);
      expect(near.isActive, isFalse);
      expect(far.isActive, isTrue);
    });

    test('a bullet that hits nothing stays active', () {
      final shot = bullet(10, 10);
      collisions.resolve([shot, Zombie(x: 0, z: 0)]);
      expect(shot.isSpent, isFalse);
    });

    test('a spent bullet cannot hit again', () {
      final first = bullet(0, 0);
      final second = bullet(0, 0);
      final target = Zombie(x: 0, z: 0);
      collisions.resolve([first, target, second]);
      // The zombie died to the first bullet, so the second is untouched.
      expect(first.isSpent, isTrue);
      expect(second.isSpent, isFalse);
    });

    test('a zombie killed this pass cannot hurt the player', () {
      final player = Player();
      final zombie = Zombie(x: 0.6, z: 0);
      final shot = bullet(0.6, 0);
      collisions.resolve([player, zombie, shot]);
      expect(player.health, Player.maxHealth);
    });

    test('a wall pushes the player out of it', () {
      final player = Player(x: 2.3, z: 0);
      collisions.resolve([player, wall]);
      expect(player.x, closeTo(2.5, 1e-9));
    });

    test('a wall pushes zombies out and takes no damage', () {
      final zombie = Zombie(x: 0, z: 1.3);
      collisions.resolve([zombie, wall]);
      expect(zombie.z, closeTo(1.5, 1e-9));
      expect(zombie.health, ZombieType.basic.health);
    });

    test('things in no rule do not interact', () {
      final a = Zombie(x: 0, z: 0);
      final b = Zombie(x: 0, z: 0);
      collisions.resolve([a, b]);
      expect(a.health, ZombieType.basic.health);
      expect(b.health, ZombieType.basic.health);
    });

    test('an empty world is fine', () {
      collisions.resolve(const []);
    });
  });
}
