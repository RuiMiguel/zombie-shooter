import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/hittable.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';
import 'package:zombie_shooter/game/simulation/wall.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';

void main() {
  group('Wall', () {
    const wall = Wall(x: 1, z: 2, halfWidth: 3, halfDepth: 4);

    test('is a solid wall-layer box', () {
      expect(wall.layer, HitLayer.wall);
      expect(wall.solidity, greaterThan(Player().solidity));
      expect(wall.hitRadius, 0);
    });

    test('takes no damage and deals none, whatever hits it', () {
      expect(wall.hitDamage, 0);
      expect(wall.isActive, isTrue);
      wall
        ..onHit(Projectile(x: 0, z: 0, velocityX: 0, velocityZ: 0))
        ..onHit(Zombie(x: 0, z: 0))
        ..pushOut(5, 5);
      expect(wall.x, 1);
      expect(wall.z, 2);
      expect(wall.isActive, isTrue);
    });

    test('does not hit once', () {
      expect(wall.hitsOnce, isFalse);
    });

    test('is more solid than anything that walks, and never walks', () {
      for (final type in ZombieType.values) {
        expect(wall.solidity, greaterThan(type.solidity));
      }
      expect(wall.stepX, 0);
      expect(wall.stepZ, 0);
    });
  });

  group('Projectile as Hittable', () {
    test('is used up by any hit and hits once', () {
      final shot = Projectile(x: 0, z: 0, velocityX: 0, velocityZ: 0);
      expect(shot.layer, HitLayer.projectile);
      expect(shot.hitsOnce, isTrue);
      expect(shot.hitDamage, Projectile.damage);
      expect(shot.hitRadius, Projectile.radius);
      expect(shot.isActive, isTrue);
      shot.onHit(const Wall(x: 0, z: 0, halfWidth: 1, halfDepth: 1));
      expect(shot.isSpent, isTrue);
      expect(shot.isActive, isFalse);
    });
  });

  group('soundWhenHitBy', () {
    final shot = Projectile(x: 0, z: 0, velocityX: 0, velocityZ: 0);
    const wall = Wall(x: 0, z: 0, halfWidth: 1, halfDepth: 1);

    test('a zombie sounds when something damaging hits it, else silent', () {
      final zombie = Zombie(x: 0, z: 0);
      expect(zombie.soundWhenHitBy(shot), HitSound.zombieHit);
      expect(zombie.soundWhenHitBy(Player()), isNull);
      expect(zombie.soundWhenHitBy(wall), isNull);
    });

    test('a wall rings for a bullet only', () {
      expect(wall.soundWhenHitBy(shot), HitSound.wallHit);
      expect(wall.soundWhenHitBy(Zombie(x: 0, z: 0)), isNull);
      expect(wall.soundWhenHitBy(Player()), isNull);
    });

    test('the player sounds hurt only when a bite can hurt', () {
      final player = Player();
      final zombie = Zombie(x: 0, z: 0);
      expect(player.soundWhenHitBy(zombie), HitSound.playerHurt);
      expect(player.soundWhenHitBy(wall), isNull);
      player.onHit(zombie);
      expect(player.soundWhenHitBy(zombie), isNull);
    });

    test('a bullet makes no sound when it is the one hit', () {
      expect(shot.soundWhenHitBy(Zombie(x: 0, z: 0)), isNull);
    });
  });

  group('solidity', () {
    test('ranks fast < bullet-proof ties < brute < wall, player = basic', () {
      final shot = Projectile(x: 0, z: 0, velocityX: 0, velocityZ: 0);
      expect(shot.solidity, lessThan(ZombieType.fast.solidity));
      expect(ZombieType.fast.solidity, lessThan(Player().solidity));
      expect(Player().solidity, ZombieType.basic.solidity);
      expect(ZombieType.brute.solidity, greaterThan(Player().solidity));
      expect(Zombie(x: 0, z: 0, type: ZombieType.brute).solidity, 3);
    });
  });

  group('Zombie as Hittable', () {
    test('loses health to a bullet and dies', () {
      final zombie = Zombie(x: 0, z: 0)..health = 1;
      expect(zombie.layer, HitLayer.zombie);
      expect(zombie.hitRadius, ZombieType.basic.radius);
      expect(zombie.hitDamage, ZombieType.basic.contactDamage);
      zombie.onHit(Projectile(x: 0, z: 0, velocityX: 0, velocityZ: 0));
      expect(zombie.isActive, isFalse);
    });

    test('is moved by pushOut', () {
      final zombie = Zombie(x: 1, z: 1)..pushOut(0.5, -0.5);
      expect(zombie.x, 1.5);
      expect(zombie.z, 0.5);
    });

    test('is not hurt by a wall', () {
      final zombie = Zombie(x: 0, z: 0)
        ..onHit(const Wall(x: 0, z: 0, halfWidth: 1, halfDepth: 1));
      expect(zombie.isActive, isTrue);
    });
  });

  group('Player as Hittable', () {
    test('loses health to a zombie, once per invulnerability window', () {
      final player = Player();
      expect(player.layer, HitLayer.player);
      expect(player.hitRadius, Player.radius);
      player
        ..onHit(Zombie(x: 0, z: 0))
        ..onHit(Zombie(x: 0, z: 0));
      expect(player.health, Player.maxHealth - ZombieType.basic.contactDamage);
      player
        ..tick(Player.invulnerability + 0.01)
        ..onHit(Zombie(x: 0, z: 0));
      expect(
        player.health,
        Player.maxHealth - 2 * ZombieType.basic.contactDamage,
      );
    });

    test('is not hurt by a wall, and health never goes below zero', () {
      final player = Player()
        ..onHit(const Wall(x: 0, z: 0, halfWidth: 1, halfDepth: 1));
      expect(player.health, Player.maxHealth);
      player
        ..health = 5
        ..onHit(Zombie(x: 0, z: 0));
      expect(player.health, 0);
    });

    test('is moved by pushOut', () {
      final player = Player()..pushOut(1, -2);
      expect(player.x, 1);
      expect(player.z, -2);
    });
  });
}
