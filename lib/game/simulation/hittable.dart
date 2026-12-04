/// What kind of thing a [Hittable] is. Collision rules pair layers, so a new
/// kind of thing only needs a layer and the right rule.
enum HitLayer { player, zombie, projectile, wall }

/// What a hit sounds like. The simulation only names it; the view decides
/// which file plays.
enum HitSound {
  /// A bullet lands in a zombie.
  zombieHit,

  /// A bullet hits a wall.
  wallHit,

  /// A zombie bites the player.
  playerHurt,
}

/// Behaviour for anything that can be hit: a circle on the ground plane that
/// reacts when something touches it.
///
/// Each thing decides for itself what a hit means. A zombie loses health, a
/// bullet is used up, the player loses health once per invulnerability
/// window, and a wall does nothing (the default). The simulation never asks
/// what kind of thing was hit; it only calls [onHit].
mixin Hittable {
  /// Which layer this belongs to, for the collision rules.
  HitLayer get layer;

  /// Center on the ground plane.
  double get x;
  double get z;

  /// Radius of the circle that counts as "touching".
  double get hitRadius;

  /// Health that touching this takes from whatever it hits. Zero by default.
  int get hitDamage => 0;

  /// Whether this still takes part in collisions. A dead zombie or a spent
  /// bullet returns false, so nothing hits it again this tick.
  bool get isActive => true;

  /// When true, it hits only the nearest thing it overlaps per rule (a bullet
  /// stops at the first target).
  bool get hitsOnce => false;

  /// How hard it is to push. When two things overlap, the one with the lower
  /// solidity is pushed out. With equal solidity the one that walked into the
  /// other is pushed back, so neither pushes the other. A wall is the most
  /// solid, so nothing moves it.
  int get solidity;

  /// How far it moved this frame, to tell who walked into whom when two
  /// things are equally solid. Zero for things that do not walk.
  double get stepX => 0;
  double get stepZ => 0;

  /// The sound of [other] touching this, or null for none (the default).
  ///
  /// Asked just before [onHit], so a thing can answer from the state it is in
  /// when hit: the player is silent while it cannot be hurt.
  HitSound? soundWhenHitBy(Hittable other) => null;

  /// Called when [other] touches this.
  void onHit(Hittable other) {}

  /// Called when a blocking thing pushes this out of the way by ([dx], [dz]).
  void pushOut(double dx, double dz) {}
}
