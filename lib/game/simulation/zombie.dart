import 'dart:math' as math;

import 'package:zombie_shooter/game/simulation/hittable.dart';

/// An enemy that walks straight at the player. Mutable for the same reason as
/// `Player`: it updates every frame.
class Zombie with Hittable {
  new({required this.x, required this.z});

  /// Movement speed in world units per second (slower than the player).
  static const speed = 3.0;

  /// Collision radius in world units.
  static const radius = 0.5;

  /// Score awarded for killing it.
  static const points = 10;

  /// Health lost by the player when a zombie touches them.
  static const contactDamage = 10;

  /// Health at spawn: one bullet kills it.
  static const maxHealth = 1;

  int health = maxHealth;

  @override
  HitLayer get layer => HitLayer.zombie;

  @override
  double get hitRadius => radius;

  @override
  int get hitDamage => contactDamage;

  /// A dead zombie is out of collisions until the simulation removes it.
  @override
  bool get isActive => health > 0;

  @override
  void onHit(Hittable other) => health -= other.hitDamage;

  @override
  void pushOut(double dx, double dz) {
    x += dx;
    z += dz;
  }

  @override
  double x;
  @override
  double z;

  /// Moves up to `speed * dt` toward ([targetX], [targetZ]) and stops there
  /// instead of overshooting or dividing by zero.
  void chase(double targetX, double targetZ, double dt) {
    final dx = targetX - x;
    final dz = targetZ - z;
    final distance = math.sqrt(dx * dx + dz * dz);
    if (distance == 0) return;
    final step = math.min(speed * dt, distance);
    x += dx / distance * step;
    z += dz / distance * step;
  }
}
