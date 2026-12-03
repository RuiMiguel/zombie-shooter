import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';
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

    test('a brute survives bullets a basic zombie would not', () {
      final bullet = Projectile(x: 0, z: 0, velocityX: 0, velocityZ: 0);
      final brute = Zombie(x: 0, z: 0, type: ZombieType.brute)..onHit(bullet);
      final basic = Zombie(x: 0, z: 0)..onHit(bullet);
      expect(brute.isActive, isTrue);
      expect(basic.isActive, isFalse);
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

    test('does not move when already on the target', () {
      final zombie = Zombie(x: 2, z: 2)..chase(2, 2, 1);
      expect(zombie.x, 2);
      expect(zombie.z, 2);
    });
  });
}
