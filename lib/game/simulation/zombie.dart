import 'dart:math' as math;

import 'package:zombie_shooter/game/simulation/hittable.dart';

/// The kinds of zombie. Each is data: the same [Zombie] behaviour with
/// different numbers, so a new kind is one more entry here (and a color in the
/// scene).
enum ZombieType {
  /// The default: one bullet kills it.
  basic(
    health: 1,
    speed: 3,
    radius: 0.5,
    height: 1,
    points: 10,
    contactDamage: 10,
    spawnWeight: 6,
  ),

  /// Twice as fast and a little smaller, but just as fragile.
  fast(
    health: 1,
    speed: 6,
    radius: 0.4,
    height: 0.8,
    points: 20,
    contactDamage: 10,
    spawnWeight: 3,
  ),

  /// Big, slow and hard to kill, and it hits hard.
  brute(
    health: 5,
    speed: 2,
    radius: 0.8,
    height: 1.6,
    points: 50,
    contactDamage: 25,
    spawnWeight: 1,
  );

  new({
    required this.health,
    required this.speed,
    required this.radius,
    required this.height,
    required this.points,
    required this.contactDamage,
    required this.spawnWeight,
  });

  /// Health at spawn; each bullet takes 1.
  final int health;

  /// Movement speed in world units per second (the player moves at 8).
  final double speed;

  /// Collision radius in world units.
  final double radius;

  /// Length of the capsule's straight middle, for drawing.
  final double height;

  /// Score awarded for killing one.
  final int points;

  /// Health the player loses when it touches one.
  final int contactDamage;

  /// How often it spawns compared with the others.
  final int spawnWeight;
}

/// An enemy that walks straight at the player. Mutable for the same reason as
/// `Player`: it updates every frame.
class Zombie with Hittable {
  new({required this.x, required this.z, this.type = ZombieType.basic})
    : health = type.health;

  final ZombieType type;

  int health;

  /// The way it faces, in radians around the vertical axis: 0 looks along +Z
  /// and a positive angle turns toward +X. It turns toward where it walks.
  double heading = 0;

  @override
  HitLayer get layer => HitLayer.zombie;

  @override
  double get hitRadius => type.radius;

  @override
  int get hitDamage => type.contactDamage;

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
    final step = math.min(type.speed * dt, distance);
    heading = math.atan2(dx, dz);
    x += dx / distance * step;
    z += dz / distance * step;
  }
}
