import 'package:zombie_shooter/game/simulation/hittable.dart';

/// An axis-aligned rectangular wall. It is hit by bullets and characters, never
/// loses anything, and nothing can stand inside it.
class Wall with Hittable {
  const new({
    required this.x,
    required this.z,
    required this.halfWidth,
    required this.halfDepth,
  });

  @override
  final double x;
  @override
  final double z;

  /// Half the size along X and along Z.
  final double halfWidth;
  final double halfDepth;

  @override
  HitLayer get layer => HitLayer.wall;

  /// A wall is a box, not a circle, so the circle rules do not use this.
  @override
  double get hitRadius => 0;

  @override
  int get solidity => 4;

  /// A wall rings when something is used up on it (a bullet). Things that
  /// merely lean on it, like a zombie, make no sound.
  @override
  HitSound? soundWhenHitBy(Hittable other) =>
      other.hitsOnce ? HitSound.wallHit : null;
}
