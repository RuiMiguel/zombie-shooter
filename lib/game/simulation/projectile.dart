import 'package:zombie_shooter/game/simulation/hittable.dart';

/// A bullet. Mutable for the same reason as `Player`: it updates every frame.
class Projectile with Hittable {
  new({
    required this.x,
    required this.z,
    required this.velocityX,
    required this.velocityZ,
  });

  /// Speed in world units per second.
  static const speed = 20.0;

  /// Seconds before a projectile disappears on its own.
  static const lifetime = 1.5;

  /// Collision radius in world units.
  static const radius = 0.15;

  @override
  double x;
  @override
  double z;
  final double velocityX;
  final double velocityZ;

  /// Health a bullet takes from what it hits.
  static const damage = 1;

  bool _spent = false;

  /// Whether it has hit something and is used up.
  bool get isSpent => _spent;

  @override
  HitLayer get layer => HitLayer.projectile;

  @override
  double get hitRadius => radius;

  @override
  int get hitDamage => damage;

  @override
  bool get isActive => !_spent;

  /// Less solid than anything, so it never counts as pushing a target.
  @override
  int get solidity => -1;

  /// A bullet stops at the first thing it hits.
  @override
  bool get hitsOnce => true;

  @override
  void onHit(Hittable other) => _spent = true;

  /// Seconds since it was fired.
  double age = 0;

  void advance(double dt) {
    x += velocityX * dt;
    z += velocityZ * dt;
    age += dt;
  }

  /// Whether it has lived out its [lifetime].
  bool get isExpired => age >= lifetime;

  /// Whether it has left the square arena of half-width [limit].
  bool isOutside(double limit) => x.abs() > limit || z.abs() > limit;
}
