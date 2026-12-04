import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/collisions.dart';
import 'package:zombie_shooter/game/simulation/hittable.dart';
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
      final near = Zombie(x: 0.2, z: 0)..health = 1;
      final far = Zombie(x: -0.5, z: 0)..health = 1;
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
      final target = Zombie(x: 0, z: 0)..health = 1;
      collisions.resolve([first, target, second]);
      // The zombie died to the first bullet, so the second is untouched.
      expect(first.isSpent, isTrue);
      expect(second.isSpent, isFalse);
    });

    test('a zombie killed this pass cannot hurt the player', () {
      final player = Player();
      final zombie = Zombie(x: 0.6, z: 0)..health = 1;
      final shot = bullet(0.6, 0);
      collisions.resolve([player, zombie, shot]);
      expect(player.health, Player.maxHealth);
    });

    test('a wall pushes the player out of it', () {
      final player = Player(x: 2.3);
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

    test('a fast zombie is pushed out of the player, who stays put', () {
      final player = Player();
      final zombie = Zombie(x: 0.6, z: 0, type: ZombieType.fast);
      collisions.resolve([player, zombie]);
      expect(player.health, Player.maxHealth - ZombieType.fast.contactDamage);
      expect(player.x, 0);
      expect(zombie.x, closeTo(Player.radius + ZombieType.fast.radius, 1e-9));
    });

    test('a basic zombie walking into the player stops; the player stays', () {
      final player = Player();
      // One step of 0.3 from 1.2 leaves it 0.1 inside the player.
      final zombie = Zombie(x: 1.2, z: 0)..chase(0, 0, 0.1);
      collisions.resolve([player, zombie]);
      expect(player.x, 0);
      expect(zombie.x, closeTo(Player.radius + ZombieType.basic.radius, 1e-9));
    });

    test('a player walking into a basic zombie is stopped by it', () {
      final player = Player(x: 0.2)
        ..stepX = -0.3
        ..stepZ = 0;
      final zombie = Zombie(x: -0.7, z: 0);
      collisions.resolve([player, zombie]);
      expect(zombie.x, -0.7);
      expect(player.x, closeTo(0.3, 1e-9));
    });

    test('two that walk into each other share the correction', () {
      // The zombie walks in at 0.3 and the player at 0.1: they overlap by 0.5
      // and the faster walker is pushed back three times as far.
      final player = Player()
        ..stepX = 0.1
        ..stepZ = 0;
      final zombie = Zombie(x: 0.8, z: 0)..chase(0, 0, 0.1);
      collisions.resolve([player, zombie]);
      expect(player.x, closeTo(-0.125, 1e-9));
      expect(zombie.x, closeTo(0.875, 1e-9));
    });

    test('equally solid and still: they split the overlap evenly', () {
      final player = Player();
      final zombie = Zombie(x: 0.8, z: 0);
      collisions.resolve([player, zombie]);
      expect(player.x, closeTo(-0.1, 1e-9));
      expect(zombie.x, closeTo(0.9, 1e-9));
    });

    test('a brute holds its ground and pushes the player out', () {
      final player = Player();
      final brute = Zombie(x: 0.8, z: 0, type: ZombieType.brute);
      collisions.resolve([player, brute]);
      expect(player.health, Player.maxHealth - ZombieType.brute.contactDamage);
      expect(brute.x, 0.8);
      expect(
        player.x,
        closeTo(0.8 - Player.radius - ZombieType.brute.radius, 1e-9),
      );
    });

    test('a zombie pushed out of the player does not end up in a wall', () {
      // The zombie sits between the player and a wall right behind it.
      final player = Player();
      final zombie = Zombie(x: 0.8, z: 0, type: ZombieType.fast);
      const behind = Wall(x: 1.5, z: 0, halfWidth: 0.2, halfDepth: 2);
      collisions.resolve([player, zombie, behind]);
      expect(zombie.x + ZombieType.fast.radius, lessThanOrEqualTo(1.3 + 1e-9));
    });

    test('a player pushed by a zombie does not end up in a wall', () {
      final player = Player(x: -0.2);
      final brute = Zombie(x: 0.6, z: 0, type: ZombieType.brute);
      const behind = Wall(x: -1.2, z: 0, halfWidth: 0.2, halfDepth: 2);
      collisions.resolve([player, brute, behind]);
      expect(player.x - Player.radius, greaterThanOrEqualTo(-1 - 1e-9));
    });

    group('sounds', () {
      List<HitSound> soundsOf(List<Hittable> things) {
        final sounds = <HitSound>[];
        collisions.resolve(things, onSound: sounds.add);
        return sounds;
      }

      test('a bullet in a zombie sounds like a zombie hit', () {
        expect(soundsOf([bullet(0, 0), Zombie(x: 0.2, z: 0)]), [
          HitSound.zombieHit,
        ]);
      });

      test('a bullet in a wall sounds like a wall hit', () {
        expect(soundsOf([bullet(2.1, 0), wall]), [HitSound.wallHit]);
      });

      test('a bite sounds once, not while the player cannot be hurt', () {
        final player = Player();
        final sounds = <HitSound>[];
        final zombie = Zombie(x: 0.6, z: 0);
        collisions
          ..resolve([player, zombie], onSound: sounds.add)
          ..resolve([player, zombie], onSound: sounds.add);
        expect(sounds, [HitSound.playerHurt]);
      });

      test('leaning on a wall or touching a zombie is silent', () {
        expect(soundsOf([Zombie(x: 2.4, z: 0), wall]), isEmpty);
        expect(soundsOf([Player(x: 2.4), wall]), isEmpty);
        expect(soundsOf([Zombie(x: 2.4, z: 0), Zombie(x: 2.4, z: 0)]), isEmpty);
      });

      test('works without a listener', () {
        collisions.resolve([bullet(0, 0), Zombie(x: 0.2, z: 0)]);
      });
    });

    test('an empty world is fine', () {
      collisions.resolve(const []);
    });
  });

  group('Collisions.separate', () {
    const collisions = Collisions();

    double gap(Zombie a, Zombie b) {
      final dx = a.x - b.x;
      final dz = a.z - b.z;
      return math.sqrt(dx * dx + dz * dz);
    }

    test('overlapping zombies are pushed apart, half each, unharmed', () {
      final a = Zombie(x: 0, z: 0);
      final b = Zombie(x: 0.6, z: 0);
      collisions.separate([a, b]);
      expect(a.x, closeTo(-0.2, 1e-9));
      expect(b.x, closeTo(0.8, 1e-9));
      expect(a.health, ZombieType.basic.health);
      expect(b.health, ZombieType.basic.health);
    });

    test('zombies already apart stay put', () {
      final a = Zombie(x: 0, z: 0);
      final b = Zombie(x: 1, z: 0);
      collisions.separate([a, b]);
      expect(a.x, 0);
      expect(b.x, 1);
    });

    test('a crowd ends up with no overlaps', () {
      final crowd = [
        for (var i = 0; i < 6; i++) Zombie(x: i * 0.1, z: i * 0.05),
      ];
      collisions.separate(crowd);
      for (var i = 0; i < crowd.length; i++) {
        for (var j = i + 1; j < crowd.length; j++) {
          expect(gap(crowd[i], crowd[j]), greaterThan(0.9));
        }
      }
    });
  });
}
