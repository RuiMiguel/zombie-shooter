import 'dart:math' as math;

import 'package:zombie_shooter/game/simulation/hittable.dart';

/// The kinds of zombie. Each is data: the same [Zombie] behavior with
/// different numbers, so a new kind is one more entry here (and a color in the
/// scene).
enum ZombieType {
  /// The default: two bullets kill it.
  basic(
    health: 2,
    speed: 3,
    radius: 0.5,
    height: 1,
    points: 10,
    contactDamage: 10,
    spawnWeight: 6,
    solidity: 2,
  ),

  /// Twice as fast and much smaller, but just as fragile.
  fast(
    health: 1,
    speed: 6,
    radius: 0.3,
    height: 0.6,
    points: 20,
    contactDamage: 10,
    spawnWeight: 3,
    solidity: 0,
  ),

  /// Big, slow and hard to kill, and it hits hard.
  brute(
    health: 5,
    speed: 2,
    radius: 0.95,
    height: 1.9,
    points: 50,
    contactDamage: 25,
    spawnWeight: 1,
    solidity: 3,
  );

  new({
    required this.health,
    required this.speed,
    required this.radius,
    required this.height,
    required this.points,
    required this.contactDamage,
    required this.spawnWeight,
    required this.solidity,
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

  /// How hard it is to push (see `Hittable.solidity`). The player is 2: the
  /// fast zombie (0) is shoved aside by the player, the basic one (2) stands
  /// its ground as the player does, and only the brute (3) can push the player.
  final int solidity;
}

/// An enemy that walks straight at the player. Mutable for the same reason as
/// `Player`: it updates every frame.
class Zombie with Hittable {
  new({required this.x, required this.z, this.type = ZombieType.basic})
    : health = type.health;

  final ZombieType type;

  int health;

  /// How long a zombie reels after a hit that does not kill it, in seconds.
  static const hitReaction = 0.35;

  /// Seconds of the hit reaction left (0 when it is not reeling). The view
  /// plays a flinch while it counts down; it has no effect on the rules.
  double hitTimer = 0;

  /// How long a dead zombie stays on the ground before it is removed, in
  /// seconds, so the view can play its fall.
  static const deathDuration = 1.0;

  /// How long the fall itself takes; the rest of [deathDuration] it lies still.
  static const fallDuration = 0.5;

  /// Seconds left before a dead zombie is removed (0 while it is alive).
  double deathTimer = 0;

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
  int get solidity => type.solidity;

  /// Only something that does damage makes a sound; touching the player does
  /// not.
  @override
  HitSound? soundWhenHitBy(Hittable other) =>
      other.hitDamage > 0 ? HitSound.zombieHit : null;

  @override
  void onHit(Hittable other) {
    health -= other.hitDamage;
    if (other.hitDamage == 0) return;
    if (health > 0) {
      hitTimer = hitReaction;
    } else {
      hitTimer = 0;
      deathTimer = deathDuration;
    }
  }

  /// Counts the hit reaction and the death timer down by [dt] seconds.
  void tick(double dt) {
    hitTimer = math.max(0, hitTimer - dt);
    deathTimer = math.max(0, deathTimer - dt);
  }

  @override
  void pushOut(double dx, double dz) {
    x += dx;
    z += dz;
  }

  @override
  double x;
  @override
  double z;

  /// How far it moved on its last [chase], for who-walked-into-whom ties.
  @override
  double stepX = 0;
  @override
  double stepZ = 0;

  /// Moves up to `speed * dt` toward ([targetX], [targetZ]) and stops there
  /// instead of overshooting or dividing by zero.
  void chase(double targetX, double targetZ, double dt) {
    final dx = targetX - x;
    final dz = targetZ - z;
    final distance = math.sqrt(dx * dx + dz * dz);
    stepX = 0;
    stepZ = 0;
    if (distance == 0) return;
    final step = math.min(type.speed * dt, distance);
    heading = math.atan2(dx, dz);
    stepX = dx / distance * step;
    stepZ = dz / distance * step;
    x += stepX;
    z += stepZ;
  }
}
