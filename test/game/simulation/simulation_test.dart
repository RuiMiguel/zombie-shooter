import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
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
}
