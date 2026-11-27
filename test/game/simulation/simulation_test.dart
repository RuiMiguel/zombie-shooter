import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';
import 'package:zombie_shooter/game/simulation/simulation.dart';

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
      expect(simulation.player.x, lessThan(0));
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
        autoAimTargets: () => const [(x: 0.0, z: 8.0), (x: 5.0, z: 0.0)],
      )..step(0.1, const InputSnapshot(firing: true, autoAim: true));
      final shot = simulation.projectiles.single;
      expect(shot.velocityX, closeTo(Projectile.speed, 1e-9));
      expect(shot.velocityZ, closeTo(0, 1e-9));
    });

    test('auto-aim fires nothing when no target is in range', () {
      final simulation = Simulation(
        autoAimTargets: () => const [(x: 50.0, z: 0.0)],
      )..step(0.1, const InputSnapshot(firing: true, autoAim: true));
      expect(simulation.projectiles, isEmpty);
    });

    test('auto-aim fires nothing when there are no targets', () {
      final simulation = Simulation()
        ..step(0.1, const InputSnapshot(firing: true, autoAim: true));
      expect(simulation.projectiles, isEmpty);
    });

    test('auto-aim ignores the aim point', () {
      final simulation =
          Simulation(autoAimTargets: () => const [(x: 0.0, z: 5.0)])..step(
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
}
