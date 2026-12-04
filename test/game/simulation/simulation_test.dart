import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/collisions.dart';
import 'package:zombie_shooter/game/simulation/hittable.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';
import 'package:zombie_shooter/game/simulation/simulation.dart';
import 'package:zombie_shooter/game/simulation/simulation_event.dart';
import 'package:zombie_shooter/game/simulation/spawner.dart';
import 'package:zombie_shooter/game/simulation/wall.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';

void main() {
  group('Simulation', () {
    late Simulation simulation;

    setUp(() {
      simulation = Simulation();
    });

    test('starts the player at the arena center', () {
      expect(simulation.player.x, 0);
      expect(simulation.player.z, 0);
    });

    test('accepts a custom player', () {
      final custom = Simulation(player: Player(x: 3, z: -2));
      expect(custom.player.x, 3);
      expect(custom.player.z, -2);
    });

    test('does not move the player when idle', () {
      simulation.step(1, InputSnapshot.idle);
      expect(simulation.player.x, 0);
      expect(simulation.player.z, 0);
    });

    test('moves at Player.speed along an axis', () {
      simulation.step(0.5, const InputSnapshot(moveX: 1));
      expect(simulation.player.x, closeTo(Player.speed * 0.5, 1e-9));
      expect(simulation.player.z, 0);
    });

    test('moves at the same speed on a diagonal', () {
      simulation.step(0.5, const InputSnapshot(moveX: 1, moveZ: 1));
      final distance = math.sqrt(
        simulation.player.x * simulation.player.x +
            simulation.player.z * simulation.player.z,
      );
      expect(distance, closeTo(Player.speed * 0.5, 1e-9));
    });

    test('keeps a partial push slower than full speed', () {
      simulation.step(1, const InputSnapshot(moveX: 0.5));
      expect(simulation.player.x, closeTo(Player.speed * 0.5, 1e-9));
    });

    test('moves in the negative direction', () {
      simulation.step(0.5, const InputSnapshot(moveX: -1, moveZ: -1));
      expect(
        simulation.player.x,
        closeTo(-Player.speed * 0.5 / math.sqrt2, 1e-9),
      );
      expect(simulation.player.z, lessThan(0));
    });

    test('stops at the arena edges, keeping the body inside', () {
      const limit = arenaSize / 2 - Player.radius;
      simulation.step(100, const InputSnapshot(moveX: 1, moveZ: 1));
      expect(simulation.player.x, limit);
      expect(simulation.player.z, limit);
      simulation.step(100, const InputSnapshot(moveX: -1, moveZ: -1));
      expect(simulation.player.x, -limit);
      expect(simulation.player.z, -limit);
    });
  });

  group('Simulation impact events', () {
    test('a bullet that kills a zombie reports a zombie hit', () {
      final events = <SimulationEvent>[];
      final simulation = Simulation(
        zombies: [Zombie(x: 0.6, z: 0)..health = 1],
        onEvent: events.add,
      )..step(0.01, const InputSnapshot(firing: true, aim: (x: 5.0, z: 0.0)));
      expect(
        events.whereType<Impact>().map((impact) => impact.sound),
        contains(HitSound.zombieHit),
      );
      expect(simulation.zombies, isEmpty);
    });

    test('a bite reports playerHurt along with PlayerHit', () {
      final events = <SimulationEvent>[];
      Simulation(zombies: [Zombie(x: 0.5, z: 0)], onEvent: events.add)
        ..step(0.01, InputSnapshot.idle)
        ..step(0.01, InputSnapshot.idle);
      expect(events.whereType<Impact>().map((impact) => impact.sound), [
        HitSound.playerHurt,
      ]);
      expect(events.whereType<PlayerHit>(), hasLength(1));
    });
  });

  group('Simulation shot event', () {
    test('reports one ShotFired per shot, none during the cooldown', () {
      final events = <SimulationEvent>[];
      Simulation(onEvent: events.add)
        ..step(0.01, const InputSnapshot(firing: true, aim: (x: 5.0, z: 0.0)))
        ..step(0.01, const InputSnapshot(firing: true, aim: (x: 5.0, z: 0.0)))
        ..step(0.3, const InputSnapshot(firing: true, aim: (x: 5.0, z: 0.0)));
      expect(events.whereType<ShotFired>(), hasLength(2));
    });
  });

  group('Simulation player heading', () {
    test('faces the direction it walks', () {
      final simulation = Simulation()..step(0.1, const InputSnapshot(moveX: 1));
      expect(simulation.player.heading, closeTo(math.pi / 2, 1e-9));
      simulation.step(0.1, const InputSnapshot(moveZ: -1));
      expect(simulation.player.heading.abs(), closeTo(math.pi, 1e-9));
    });

    test('keeps its heading when it stands still', () {
      final simulation = Simulation()
        ..step(0.1, const InputSnapshot(moveX: 1))
        ..step(0.1, InputSnapshot.idle);
      expect(simulation.player.heading, closeTo(math.pi / 2, 1e-9));
    });

    test('faces the target while firing, even between shots', () {
      final simulation = Simulation()
        // Walking one way while shooting the other: the aim wins.
        ..step(
          0.01,
          const InputSnapshot(moveX: 1, firing: true, aim: (x: 0.0, z: 5.0)),
        )
        ..step(
          0.01,
          const InputSnapshot(moveX: 1, firing: true, aim: (x: -5.0, z: 0.0)),
        );
      // The second step is inside the fire cooldown: no shot, still turned.
      expect(simulation.projectiles, hasLength(1));
      expect(simulation.player.heading, closeTo(-math.pi / 2, 1e-9));
    });
  });

  group('Simulation shooting', () {
    const fireRight = InputSnapshot(firing: true, aim: (x: 10.0, z: 0.0));

    test('does not fire when not firing', () {
      final simulation = Simulation()
        ..step(0.1, const InputSnapshot(aim: (x: 10.0, z: 0.0)));
      expect(simulation.projectiles, isEmpty);
    });

    test('fires toward the aim point at projectile speed', () {
      final simulation = Simulation()..step(0.1, fireRight);
      expect(simulation.projectiles, hasLength(1));
      final shot = simulation.projectiles.single;
      expect(shot.velocityX, closeTo(Projectile.speed, 1e-9));
      expect(shot.velocityZ, closeTo(0, 1e-9));
    });

    test('fires along a diagonal at the same speed', () {
      final simulation = Simulation()
        ..step(0.1, const InputSnapshot(firing: true, aim: (x: 3.0, z: 4.0)));
      final shot = simulation.projectiles.single;
      expect(shot.velocityX, closeTo(Projectile.speed * 0.6, 1e-9));
      expect(shot.velocityZ, closeTo(Projectile.speed * 0.8, 1e-9));
    });

    test('starts the shot at the player', () {
      final simulation = Simulation(player: Player(x: 2, z: -3))
        ..step(0.1, const InputSnapshot(firing: true, aim: (x: 9.0, z: -3.0)));
      final shot = simulation.projectiles.single;
      expect(shot.x, closeTo(2, 1e-9));
      expect(shot.z, closeTo(-3, 1e-9));
    });

    test('does not fire without an aim point', () {
      final simulation = Simulation()
        ..step(0.1, const InputSnapshot(firing: true));
      expect(simulation.projectiles, isEmpty);
    });

    test('does not fire when aiming at the player itself', () {
      final simulation = Simulation()
        ..step(0.1, const InputSnapshot(firing: true, aim: (x: 0.0, z: 0.0)));
      expect(simulation.projectiles, isEmpty);
    });

    test('fires once per cooldown', () {
      final simulation = Simulation();
      final seen = <Projectile>{};
      // 60 frames of 1/60 s is one second of holding the trigger.
      for (var i = 0; i < 60; i++) {
        simulation.step(1 / 60, fireRight);
        seen.addAll(simulation.projectiles);
      }
      // Shots at about 0, 0.25, 0.5 and 0.75 s.
      expect(seen, hasLength(4));
    });

    test('cannot fire again before the cooldown ends', () {
      final simulation = Simulation()
        ..step(0.1, fireRight)
        ..step(0.1, fireRight);
      expect(simulation.projectiles, hasLength(1));
      simulation.step(0.1, fireRight);
      expect(simulation.projectiles, hasLength(1));
      simulation.step(0.1, fireRight); // 0.4 s since the first shot
      expect(simulation.projectiles, hasLength(2));
    });

    test('moves projectiles every step', () {
      final simulation = Simulation()
        ..step(0.1, fireRight)
        ..step(0.1, InputSnapshot.idle);
      expect(
        simulation.projectiles.single.x,
        closeTo(Projectile.speed * 0.1, 1e-9),
      );
    });

    test('removes a projectile that leaves the arena', () {
      final simulation = Simulation()
        ..step(0.1, fireRight)
        // 15 units to the edge at 20 u/s: gone within one second.
        ..step(0.1, InputSnapshot.idle);
      expect(simulation.projectiles, hasLength(1));
      for (var i = 0; i < 8; i++) {
        simulation.step(0.1, InputSnapshot.idle);
      }
      expect(simulation.projectiles, isEmpty);
    });

    test('auto-aim fires at the nearest target in range', () {
      final simulation = Simulation(
        zombies: [Zombie(x: 0, z: 8), Zombie(x: 5, z: 0)],
      )..step(0.1, const InputSnapshot(firing: true, autoAim: true));
      final shot = simulation.projectiles.single;
      expect(shot.velocityX, closeTo(Projectile.speed, 1e-9));
      expect(shot.velocityZ, closeTo(0, 1e-9));
    });

    test('auto-aim fires nothing when no target is in range', () {
      final simulation = Simulation(zombies: [Zombie(x: 50, z: 0)])
        ..step(0.1, const InputSnapshot(firing: true, autoAim: true));
      expect(simulation.projectiles, isEmpty);
    });

    test('auto-aim fires nothing when there are no targets', () {
      final simulation = Simulation()
        ..step(0.1, const InputSnapshot(firing: true, autoAim: true));
      expect(simulation.projectiles, isEmpty);
    });

    test('auto-aim ignores the aim point', () {
      final simulation = Simulation(zombies: [Zombie(x: 0, z: 5)])
        ..step(
          0.1,
          const InputSnapshot(
            firing: true,
            autoAim: true,
            aim: (x: 10.0, z: 0.0),
          ),
        );
      expect(simulation.projectiles.single.velocityZ, closeTo(20, 1e-9));
    });
  });

  group('Simulation walkTo', () {
    const toRight = InputSnapshot(walkTo: (x: 10.0, z: 0.0));

    test('walks toward the target at Player.speed', () {
      final simulation = Simulation()..step(0.5, toRight);
      expect(simulation.player.x, closeTo(Player.speed * 0.5, 1e-9));
      expect(simulation.player.z, closeTo(0, 1e-9));
    });

    test('stops exactly on the target instead of overshooting', () {
      final simulation = Simulation()
        ..step(1, toRight)
        ..step(1, toRight)
        ..step(1, toRight);
      expect(simulation.player.x, closeTo(10, 1e-9));
    });

    test('does nothing when already on the target', () {
      final simulation = Simulation(player: Player(x: 10))..step(0.5, toRight);
      expect(simulation.player.x, 10);
    });

    test('keys or stick override the target', () {
      final simulation = Simulation()
        ..step(0.5, const InputSnapshot(moveZ: 1, walkTo: (x: 10.0, z: 0.0)));
      expect(simulation.player.x, 0);
      expect(simulation.player.z, closeTo(Player.speed * 0.5, 1e-9));
    });

    test('a zero step does not move or divide by zero', () {
      final simulation = Simulation()..step(0, toRight);
      expect(simulation.player.x, 0);
    });
  });

  group('Simulation zombies', () {
    late List<SimulationEvent> events;

    setUp(() {
      events = [];
    });

    Simulation world(List<Zombie> zombies, {Spawner? spawner}) =>
        Simulation(zombies: zombies, spawner: spawner, onEvent: events.add);

    test('zombies chase the player', () {
      final simulation = world([Zombie(x: 10, z: 0)])
        ..step(1, InputSnapshot.idle);
      expect(
        simulation.zombies.single.x,
        closeTo(10 - ZombieType.basic.speed, 1e-9),
      );
    });

    test('spawns zombies through the spawner', () {
      final simulation = world(
        [],
        spawner: Spawner(arenaSize: arenaSize, random: math.Random(3)),
      )..step(Spawner.interval, InputSnapshot.idle);
      expect(simulation.zombies, hasLength(1));
    });

    test('a projectile kills a zombie and is consumed', () {
      final simulation = world([Zombie(x: 3, z: 0)..health = 1])
        ..step(0.1, const InputSnapshot(firing: true, aim: (x: 5.0, z: 0.0)))
        ..step(0.1, InputSnapshot.idle);
      expect(simulation.zombies, isEmpty);
      expect(simulation.projectiles, isEmpty);
      final kill = events.whereType<ZombieKilled>().single;
      expect(kill.points, ZombieType.basic.points);
    });

    test('a killed zombie lies there for a while, then goes', () {
      final victim = Zombie(x: 3, z: 0)..health = 1;
      final simulation = world([victim])
        ..step(0.1, const InputSnapshot(firing: true, aim: (x: 5.0, z: 0.0)))
        ..step(0.1, InputSnapshot.idle);
      expect(simulation.zombies, isEmpty);
      expect(simulation.corpses, [victim]);
      simulation.step(Zombie.deathDuration + 0.1, InputSnapshot.idle);
      expect(simulation.corpses, isEmpty);
    });

    test('a projectile kills only the nearest zombie it overlaps', () {
      final simulation =
          world([
              Zombie(x: 0.4, z: 0)..health = 1,
              Zombie(x: -0.4, z: 0.1)..health = 1,
            ])
            // Fired at the player's feet with both zombies in reach.
            ..step(
              0.01,
              const InputSnapshot(firing: true, aim: (x: 1.0, z: 0.0)),
            );
      expect(events.whereType<ZombieKilled>(), hasLength(1));
      expect(simulation.zombies, hasLength(1));
    });

    test('a zombie touching the player hurts them once per window', () {
      final simulation = world([Zombie(x: 0.5, z: 0), Zombie(x: -0.5, z: 0)])
        ..step(0.01, InputSnapshot.idle);
      expect(
        simulation.player.health,
        Player.maxHealth - ZombieType.basic.contactDamage,
      );
      expect(events.whereType<PlayerHit>(), hasLength(1));
      expect(
        events.whereType<PlayerHit>().single.remainingHealth,
        Player.maxHealth - ZombieType.basic.contactDamage,
      );
    });

    test('a zombie touching the player is not harmed by it', () {
      final zombie = Zombie(x: 0.5, z: 0);
      world([zombie]).step(0.01, InputSnapshot.idle);
      expect(zombie.health, ZombieType.basic.health);
      expect(events.whereType<ZombieKilled>(), isEmpty);
    });

    test('zombies chasing the player do not end up on top of each other', () {
      final first = Zombie(x: 5, z: 0);
      final second = Zombie(x: 5, z: 0.1);
      final simulation = world([first, second]);
      for (var i = 0; i < 120; i++) {
        simulation.step(1 / 60, InputSnapshot.idle);
      }
      final dx = first.x - second.x;
      final dz = first.z - second.z;
      expect(math.sqrt(dx * dx + dz * dz), greaterThanOrEqualTo(0.99));
    });

    test('a basic zombie reaches the player and cannot push them', () {
      final zombie = Zombie(x: 3, z: 0);
      final simulation = world([zombie]);
      for (var i = 0; i < 180; i++) {
        simulation.step(1 / 60, InputSnapshot.idle);
      }
      expect(simulation.player.x, closeTo(0, 1e-9));
      expect(zombie.x, closeTo(Player.radius + zombie.type.radius, 1e-6));
    });

    test('a brute reaches the player and pushes them back', () {
      final brute = Zombie(x: 3, z: 0, type: ZombieType.brute);
      final simulation = world([brute]);
      for (var i = 0; i < 180; i++) {
        simulation.step(1 / 60, InputSnapshot.idle);
      }
      expect(simulation.player.x, lessThan(-1));
      expect(
        brute.x - simulation.player.x,
        closeTo(Player.radius + brute.type.radius, 1e-6),
      );
    });

    test('a brute blocks the player, who cannot walk through it', () {
      final brute = Zombie(x: 2, z: 0, type: ZombieType.brute);
      final simulation = world([brute]);
      for (var i = 0; i < 60; i++) {
        simulation.step(1 / 60, const InputSnapshot(moveX: 1));
      }
      // A full second of pushing right never gets the player past the brute,
      // and they never overlap.
      expect(simulation.player.x, lessThan(brute.x));
      expect(
        brute.x - simulation.player.x,
        greaterThanOrEqualTo(Player.radius + brute.type.radius - 1e-9),
      );
    });

    test('hits again after the invulnerability window', () {
      final simulation = world([Zombie(x: 0.5, z: 0)])
        ..step(0.01, InputSnapshot.idle)
        ..step(Player.invulnerability - 0.1, InputSnapshot.idle);
      expect(events.whereType<PlayerHit>(), hasLength(1));
      simulation.step(0.2, InputSnapshot.idle);
      expect(events.whereType<PlayerHit>(), hasLength(2));
    });

    test('a zombie shot this tick does not hurt the player', () {
      // The zombie touches the player, and the new bullet starts on top of it.
      world([Zombie(x: 0.6, z: 0)..health = 1])
          .step(0.01, const InputSnapshot(firing: true, aim: (x: 1.0, z: 0.0)));
      expect(events.whereType<ZombieKilled>(), hasLength(1));
      expect(events.whereType<PlayerHit>(), isEmpty);
    });

    test('PlayerDied fires once and stepping then stops', () {
      final simulation = world([Zombie(x: 0.5, z: 0)]);
      // One bite per invulnerability window until the player is dead.
      while (!simulation.isOver) {
        simulation.step(Player.invulnerability + 0.01, InputSnapshot.idle);
      }
      expect(simulation.isOver, isTrue);
      expect(simulation.player.health, 0);
      expect(events.whereType<PlayerDied>(), hasLength(1));
      expect(events.last, isA<PlayerDied>());
      expect(
        events.whereType<PlayerHit>(),
        hasLength(Player.maxHealth ~/ ZombieType.basic.contactDamage),
      );

      final zombieBefore = simulation.zombies.single.x;
      final playerBefore = simulation.player.x;
      simulation.step(1, const InputSnapshot(moveX: 1));
      expect(simulation.zombies.single.x, zombieBefore);
      expect(simulation.player.x, playerBefore);
    });

    test('works without an event listener', () {
      final simulation = Simulation(zombies: [Zombie(x: 0.5, z: 0)])
        ..step(0.01, InputSnapshot.idle);
      expect(
        simulation.player.health,
        Player.maxHealth - ZombieType.basic.contactDamage,
      );
    });
  });

  group('Simulation walls', () {
    const wall = Wall(x: 3, z: 0, halfWidth: 0.5, halfDepth: 3);

    test('exposes its walls, which cannot be changed', () {
      final simulation = Simulation(walls: const [wall]);
      expect(simulation.walls, [wall]);
      expect(simulation.walls.clear, throwsUnsupportedError);
    });

    test('the arena has walls clear of the player start', () {
      final simulation = Simulation(walls: arenaWalls);
      for (final arenaWall in arenaWalls) {
        expect(overlapOf(simulation.player, arenaWall), isNull);
      }
    });

    test('the player cannot walk into a wall', () {
      final simulation = Simulation(walls: const [wall]);
      for (var i = 0; i < 20; i++) {
        simulation.step(0.1, const InputSnapshot(moveX: 1));
      }
      expect(
        simulation.player.x,
        lessThanOrEqualTo(wall.x - wall.halfWidth - Player.radius + 1e-9),
      );
    });

    test('a wall stops a bullet before the zombie behind it', () {
      final events = <SimulationEvent>[];
      final simulation = Simulation(
        walls: const [wall],
        zombies: [Zombie(x: 6, z: 0)],
        onEvent: events.add,
      )..step(0.1, const InputSnapshot(firing: true, aim: (x: 9.0, z: 0.0)));
      for (var i = 0; i < 8; i++) {
        simulation.step(0.05, InputSnapshot.idle);
      }
      expect(simulation.projectiles, isEmpty);
      expect(events.whereType<ZombieKilled>(), isEmpty);
      expect(simulation.zombies, hasLength(1));
    });

    test('a zombie is held back by a wall', () {
      final simulation = Simulation(
        walls: const [wall],
        zombies: [Zombie(x: 6, z: 0)],
      );
      for (var i = 0; i < 30; i++) {
        simulation.step(0.1, InputSnapshot.idle);
      }
      expect(
        simulation.zombies.single.x,
        greaterThanOrEqualTo(
          wall.x + wall.halfWidth + ZombieType.basic.radius - 1e-9,
        ),
      );
    });

    test('a brute takes five bullets and scores its own points', () {
      final events = <SimulationEvent>[];
      final simulation = Simulation(
        zombies: [Zombie(x: 0, z: 6, type: ZombieType.brute)],
        onEvent: events.add,
      );
      for (var i = 0; i < 40 && !events.any((e) => e is ZombieKilled); i++) {
        simulation.step(0.05, const InputSnapshot(firing: true, autoAim: true));
      }
      final kill = events.whereType<ZombieKilled>().single;
      expect(kill.points, ZombieType.brute.points);
    });
  });
}
