import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/spawner.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';

void main() {
  group('Spawner', () {
    late Spawner spawner;

    setUp(() {
      spawner = Spawner(arenaSize: 30, random: math.Random(1));
    });

    Spawner builder() => Spawner(arenaSize: 30);

    test('can be created without a Random', () {
      expect(builder().update(0, playerX: 0, playerZ: 0, alive: 0), isNull);
    });

    test('spawns nothing before the interval has passed', () {
      expect(spawner.update(0.5, playerX: 0, playerZ: 0, alive: 0), isNull);
    });

    test('spawns one zombie per interval', () {
      final first = spawner.update(
        Spawner.interval,
        playerX: 0,
        playerZ: 0,
        alive: 0,
      );
      expect(first, isA<Zombie>());
      expect(spawner.update(0.1, playerX: 0, playerZ: 0, alive: 1), isNull);
    });

    test('places zombies on the arena edge', () {
      for (var i = 0; i < 100; i++) {
        final zombie = spawner.update(
          Spawner.interval,
          playerX: 0,
          playerZ: 0,
          alive: 0,
        )!;
        expect(math.max(zombie.x.abs(), zombie.z.abs()), 15);
      }
    });

    test('never spawns within the minimum distance of the player', () {
      // The player stands near an edge, so many tries land too close.
      for (var i = 0; i < 200; i++) {
        final zombie = spawner.update(
          Spawner.interval,
          playerX: 14,
          playerZ: 14,
          alive: 0,
        );
        if (zombie == null) continue;
        final dx = zombie.x - 14;
        final dz = zombie.z - 14;
        expect(
          math.sqrt(dx * dx + dz * dz),
          greaterThanOrEqualTo(Spawner.minPlayerDistance),
        );
      }
    });

    test('keeps the spawn due when every try was too close', () {
      // A tiny arena: every edge point is within 8 units of the center.
      final tiny = Spawner(arenaSize: 4, random: math.Random(1));
      expect(
        tiny.update(Spawner.interval, playerX: 0, playerZ: 0, alive: 0),
        isNull,
      );
      // Once the player moves away it spawns without waiting another interval.
      expect(tiny.update(0, playerX: 20, playerZ: 20, alive: 0), isNotNull);
    });

    test('spawns nothing at the cap', () {
      expect(
        spawner.update(
          Spawner.interval,
          playerX: 0,
          playerZ: 0,
          alive: Spawner.maxZombies,
        ),
        isNull,
      );
    });

    test('does not burst after the cap lifts', () {
      // A long time at the cap must not bank spawns for later.
      for (var i = 0; i < 100; i++) {
        spawner.update(1, playerX: 0, playerZ: 0, alive: Spawner.maxZombies);
      }
      expect(spawner.update(0, playerX: 0, playerZ: 0, alive: 10), isNotNull);
      expect(spawner.update(0.1, playerX: 0, playerZ: 0, alive: 11), isNull);
    });

    test('is repeatable with the same seed', () {
      final a = Spawner(arenaSize: 30, random: math.Random(7));
      final b = Spawner(arenaSize: 30, random: math.Random(7));
      final first = a.update(1, playerX: 0, playerZ: 0, alive: 0)!;
      final second = b.update(1, playerX: 0, playerZ: 0, alive: 0)!;
      expect(first.x, second.x);
      expect(first.z, second.z);
    });

    test('spawns every type, the common ones more often', () {
      final spawner = Spawner(arenaSize: 30, random: math.Random(3));
      final counts = <ZombieType, int>{};
      for (var i = 0; i < 600; i++) {
        final zombie = spawner.update(1, playerX: 0, playerZ: 0, alive: 0);
        counts.update(zombie!.type, (n) => n + 1, ifAbsent: () => 1);
      }
      expect(counts.keys, unorderedEquals(ZombieType.values));
      expect(counts[ZombieType.basic], greaterThan(counts[ZombieType.fast]!));
      expect(counts[ZombieType.fast], greaterThan(counts[ZombieType.brute]!));
    });
  });
}
