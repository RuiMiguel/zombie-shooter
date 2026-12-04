import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';
import 'package:zombie_shooter/game/simulation/wall.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';

void main() {
  group('Zombie', () {
    test("chases the target at its type's speed", () {
      final zombie = Zombie(x: 10, z: 0)..chase(0, 0, 1);
      expect(zombie.x, closeTo(10 - ZombieType.basic.speed, 1e-9));
      expect(zombie.z, 0);
    });

    test('moves diagonally at the same speed', () {
      final zombie = Zombie(x: 3, z: 4)..chase(0, 0, 1);
      expect(zombie.x, closeTo(3 - ZombieType.basic.speed * 0.6, 1e-9));
      expect(zombie.z, closeTo(4 - ZombieType.basic.speed * 0.8, 1e-9));
    });

    test('stops on the target instead of overshooting', () {
      final zombie = Zombie(x: 1, z: 0)..chase(0, 0, 10);
      expect(zombie.x, 0);
      expect(zombie.z, 0);
    });

    test('a fast zombie covers more ground than a brute', () {
      final fast = Zombie(x: 10, z: 0, type: ZombieType.fast)..chase(0, 0, 1);
      final brute = Zombie(x: 10, z: 0, type: ZombieType.brute)..chase(0, 0, 1);
      expect(fast.x, closeTo(10 - ZombieType.fast.speed, 1e-9));
      expect(brute.x, closeTo(10 - ZombieType.brute.speed, 1e-9));
    });

    test('takes its health, size and damage from its type', () {
      final brute = Zombie(x: 0, z: 0, type: ZombieType.brute);
      expect(brute.health, ZombieType.brute.health);
      expect(brute.hitRadius, ZombieType.brute.radius);
      expect(brute.hitDamage, ZombieType.brute.contactDamage);
    });

    test('bullets to kill: fast 1, basic 2, brute 5', () {
      for (final (type, bullets) in [
        (ZombieType.fast, 1),
        (ZombieType.basic, 2),
        (ZombieType.brute, 5),
      ]) {
        final zombie = Zombie(x: 0, z: 0, type: type);
        for (var i = 1; i < bullets; i++) {
          zombie.onHit(Projectile(x: 0, z: 0, velocityX: 0, velocityZ: 0));
          expect(zombie.isActive, isTrue, reason: '$type after $i');
        }
        zombie.onHit(Projectile(x: 0, z: 0, velocityX: 0, velocityZ: 0));
        expect(zombie.isActive, isFalse, reason: '$type after $bullets');
      }
    });

    test('faces the way it walks', () {
      expect(
        (Zombie(x: 0, z: 5)..chase(0, 0, 0.1)).heading,
        closeTo(math.pi, 1e-9),
      );
      expect(
        (Zombie(x: 5, z: 0)..chase(0, 0, 0.1)).heading,
        closeTo(-math.pi / 2, 1e-9),
      );
      expect((Zombie(x: 0, z: -5)..chase(0, 0, 0.1)).heading, closeTo(0, 1e-9));
    });

    test('keeps its heading when it does not move', () {
      final zombie = Zombie(x: 5, z: 0)..chase(0, 0, 0.1);
      final heading = zombie.heading;
      zombie
        ..x = 2
        ..z = 2
        ..chase(2, 2, 1);
      expect(zombie.heading, heading);
    });

    group('hit reaction', () {
      Projectile bullet() => Projectile(x: 0, z: 0, velocityX: 0, velocityZ: 0);

      test('a bullet that does not kill makes it reel', () {
        final brute = Zombie(x: 0, z: 0, type: ZombieType.brute)
          ..onHit(bullet());
        expect(brute.hitTimer, Zombie.hitReaction);
      });

      test('a killing bullet does not', () {
        final zombie = Zombie(x: 0, z: 0, type: ZombieType.fast)
          ..onHit(bullet());
        expect(zombie.isActive, isFalse);
        expect(zombie.hitTimer, 0);
      });

      test('a killing bullet starts the death timer, which counts down', () {
        final zombie = Zombie(x: 0, z: 0, type: ZombieType.fast)
          ..onHit(bullet());
        expect(zombie.deathTimer, Zombie.deathDuration);
        zombie.tick(0.4);
        expect(zombie.deathTimer, closeTo(Zombie.deathDuration - 0.4, 1e-9));
        zombie.tick(10);
        expect(zombie.deathTimer, 0);
      });

      test('a living zombie has no death timer', () {
        expect(Zombie(x: 0, z: 0).deathTimer, 0);
      });

      test('touching something harmless does not', () {
        final brute = Zombie(x: 0, z: 0, type: ZombieType.brute)
          ..onHit(const Wall(x: 0, z: 0, halfWidth: 1, halfDepth: 1));
        expect(brute.hitTimer, 0);
      });

      test('counts down to zero and stays there', () {
        final brute = Zombie(x: 0, z: 0, type: ZombieType.brute)
          ..onHit(bullet())
          ..tick(0.1);
        expect(brute.hitTimer, closeTo(Zombie.hitReaction - 0.1, 1e-9));
        brute.tick(10);
        expect(brute.hitTimer, 0);
      });
    });

    test('does not move when already on the target', () {
      final zombie = Zombie(x: 2, z: 2)..chase(2, 2, 1);
      expect(zombie.x, 2);
      expect(zombie.z, 2);
    });
  });
}
