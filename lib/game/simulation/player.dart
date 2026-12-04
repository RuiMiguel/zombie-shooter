import 'dart:math' as math;

import 'package:zombie_shooter/game/simulation/hittable.dart';

/// The player's state. Intentionally mutable: it is updated at 60 Hz by the
/// simulation, where allocating a new object per frame would be wasteful.
class Player with Hittable {
  new({this.x = 0, this.z = 0});

  /// Movement speed in world units per second.
  static const speed = 8.0;

  /// Collision radius in world units.
  static const radius = 0.5;

  /// Health at the start of a run.
  static const maxHealth = 10000;

  /// Seconds the player cannot be hurt again after a hit.
  static const invulnerability = 0.5;

  /// The way the player faces, in radians around the vertical axis (0 looks
  /// along +Z, a positive angle turns toward +X). It turns toward where the
  /// player walks and, while shooting, toward the target.
  double heading = 0;

  /// Remaining health; the player dies at 0.
  int health = maxHealth;

  double _invulnerable = 0;

  /// Counts the invulnerability window down by [dt] seconds.
  void tick(double dt) => _invulnerable = math.max(0, _invulnerable - dt);

  @override
  HitLayer get layer => HitLayer.player;

  @override
  double get hitRadius => radius;

  /// As solid as a basic zombie: neither pushes the other. Only the brute is
  /// more solid, and the fast zombie less.
  @override
  int get solidity => 2;

  /// A bite sounds only when it hurts, so not while invulnerable.
  @override
  HitSound? soundWhenHitBy(Hittable other) =>
      _invulnerable == 0 && other.hitDamage > 0 ? HitSound.playerHurt : null;

  /// Anything that hurts the player does so once per invulnerability window,
  /// however many things touch at once.
  @override
  void onHit(Hittable other) {
    if (_invulnerable > 0 || other.hitDamage == 0) return;
    health = math.max(0, health - other.hitDamage);
    _invulnerable = invulnerability;
  }

  @override
  void pushOut(double dx, double dz) {
    x += dx;
    z += dz;
  }

  /// Position on the ground plane. The simulation is 2D: Y (up) is a rendering
  /// concern.
  @override
  double x;
  @override
  double z;

  /// How far it moved on the last step (see `Hittable.stepX`).
  @override
  double stepX = 0;
  @override
  double stepZ = 0;
}
