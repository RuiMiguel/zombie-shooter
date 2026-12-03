import 'dart:math' as math;

import 'package:zombie_shooter/game/simulation/zombie.dart';

/// Creates zombies at a fixed interval on the edge of the arena.
///
/// The [math.Random] is injected so tests can seed it and get repeatable
/// positions.
class Spawner {
  new({required this.arenaSize, math.Random? random})
    : _random = random ?? math.Random();

  /// Seconds between spawns.
  static const interval = 1.0;

  /// The most zombies alive at once.
  static const maxZombies = 50;

  /// Zombies never appear closer than this to the player.
  static const minPlayerDistance = 8.0;

  /// How many edge points are tried before giving up on this spawn.
  static const _attempts = 10;

  final double arenaSize;
  final math.Random _random;

  double _timer = 0;

  /// Advances the timer by [dt] and returns a new zombie when one is due, or
  /// null. [alive] is how many zombies exist now; at [maxZombies] nothing
  /// spawns.
  Zombie? update(
    double dt, {
    required double playerX,
    required double playerZ,
    required int alive,
  }) {
    _timer += dt;
    if (_timer < interval) return null;
    if (alive >= maxZombies) {
      // Keep the spawn due without letting the timer grow, or freed slots
      // would refill on consecutive frames.
      _timer = interval;
      return null;
    }

    for (var i = 0; i < _attempts; i++) {
      final (x, z) = _edgePoint();
      final dx = x - playerX;
      final dz = z - playerZ;
      if (math.sqrt(dx * dx + dz * dz) >= minPlayerDistance) {
        _timer -= interval;
        return Zombie(x: x, z: z, type: _pickType());
      }
    }
    // The player stands where every try landed; the timer stays due, so the
    // next step tries again.
    return null;
  }

  /// A type chosen at random, each in proportion to its `spawnWeight`.
  ZombieType _pickType() {
    final total = ZombieType.values.fold(0, (sum, t) => sum + t.spawnWeight);
    var roll = _random.nextInt(total);
    for (final type in ZombieType.values) {
      roll -= type.spawnWeight;
      if (roll < 0) return type;
    }
    // Unreachable: the weights sum to `total`.
    return ZombieType.basic;
  }

  /// A random point on the border of the arena.
  (double, double) _edgePoint() {
    final half = arenaSize / 2;
    final along = _random.nextDouble() * arenaSize - half;
    final side = _random.nextInt(4);
    return switch (side) {
      0 => (along, half),
      1 => (along, -half),
      2 => (half, along),
      _ => (-half, along),
    };
  }
}
