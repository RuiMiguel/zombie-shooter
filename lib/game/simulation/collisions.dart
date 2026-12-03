import 'dart:math' as math;

import 'package:zombie_shooter/game/simulation/hittable.dart';
import 'package:zombie_shooter/game/simulation/wall.dart';

/// How far two things overlap: `depth` world units, along the unit normal
/// (`nx`, `nz`) that points from the second thing toward the first.
typedef Overlap = ({double nx, double nz, double depth});

/// The overlap of [a] and [b], or null when they are apart.
///
/// Both circles: compare the distance between centers with the radii. A circle
/// and a `Wall`: find the point of the box nearest the circle's center. Two
/// walls never collide.
Overlap? overlapOf(Hittable a, Hittable b) {
  if (a is Wall) {
    if (b is Wall) return null;
    final flipped = overlapOf(b, a);
    return flipped == null
        ? null
        : (nx: -flipped.nx, nz: -flipped.nz, depth: flipped.depth);
  }
  return b is Wall ? _circleInBox(a, b) : _circles(a, b);
}

Overlap? _circles(Hittable a, Hittable b) {
  final dx = a.x - b.x;
  final dz = a.z - b.z;
  final distance = math.sqrt(dx * dx + dz * dz);
  final depth = a.hitRadius + b.hitRadius - distance;
  if (depth < 0) return null;
  // Exactly on top of each other has no direction; any one will do.
  if (distance == 0) return (nx: 1, nz: 0, depth: depth);
  return (nx: dx / distance, nz: dz / distance, depth: depth);
}

Overlap? _circleInBox(Hittable circle, Wall box) {
  final nearestX = circle.x.clamp(box.x - box.halfWidth, box.x + box.halfWidth);
  final nearestZ = circle.z.clamp(box.z - box.halfDepth, box.z + box.halfDepth);
  final dx = circle.x - nearestX;
  final dz = circle.z - nearestZ;
  final distance = math.sqrt(dx * dx + dz * dz);
  if (distance > 0) {
    final depth = circle.hitRadius - distance;
    if (depth < 0) return null;
    return (nx: dx / distance, nz: dz / distance, depth: depth);
  }

  // The circle's center is inside the box: leave by the nearest face.
  final toRight = box.x + box.halfWidth - circle.x;
  final toLeft = circle.x - (box.x - box.halfWidth);
  final toTop = box.z + box.halfDepth - circle.z;
  final toBottom = circle.z - (box.z - box.halfDepth);
  final shortest = [toRight, toLeft, toTop, toBottom].reduce(math.min);
  final depth = circle.hitRadius + shortest;
  if (shortest == toRight) return (nx: 1, nz: 0, depth: depth);
  if (shortest == toLeft) return (nx: -1, nz: 0, depth: depth);
  if (shortest == toTop) return (nx: 0, nz: 1, depth: depth);
  return (nx: 0, nz: -1, depth: depth);
}

/// Decides which things touch and tells them. The rules are data: pairs of
/// layers, in the order they run. A new kind of thing needs no new code here,
/// only a layer and, if it should hit something new, a pair.
class Collisions {
  const new();

  /// The order matters.
  ///
  /// Walls come first, so a bullet is stopped before it reaches a zombie behind
  /// the wall and movers are pushed out before anything else reads where they
  /// are. Bullets hit zombies before zombies hit the player, so a zombie shot
  /// this tick cannot also hurt the player (it is no longer active).
  static const rules = <(HitLayer, HitLayer)>[
    (HitLayer.projectile, HitLayer.wall),
    (HitLayer.player, HitLayer.wall),
    (HitLayer.zombie, HitLayer.wall),
    (HitLayer.projectile, HitLayer.zombie),
    (HitLayer.zombie, HitLayer.player),
  ];

  void resolve(Iterable<Hittable> hittables) {
    final byLayer = <HitLayer, List<Hittable>>{};
    for (final hittable in hittables) {
      (byLayer[hittable.layer] ??= []).add(hittable);
    }

    for (final (firstLayer, secondLayer) in rules) {
      final seconds = byLayer[secondLayer] ?? const <Hittable>[];
      for (final first in byLayer[firstLayer] ?? const <Hittable>[]) {
        for (final second in _touched(first, seconds)) {
          first.onHit(second);
          second.onHit(first);
          if (second.blocksMovement) {
            // Recompute: an earlier push may have changed the overlap.
            final overlap = overlapOf(first, second);
            if (overlap != null) {
              first.pushOut(
                overlap.nx * overlap.depth,
                overlap.nz * overlap.depth,
              );
            }
          }
        }
      }
    }
  }

  /// The things in [candidates] that [first] touches: all of them, or only the
  /// deepest overlap when [first] hits once.
  Iterable<Hittable> _touched(Hittable first, List<Hittable> candidates) {
    if (!first.isActive) return const [];
    Hittable? deepest;
    var deepestDepth = -1.0;
    final all = <Hittable>[];
    for (final candidate in candidates) {
      if (!candidate.isActive) continue;
      final overlap = overlapOf(first, candidate);
      if (overlap == null) continue;
      all.add(candidate);
      if (overlap.depth > deepestDepth) {
        deepest = candidate;
        deepestDepth = overlap.depth;
      }
    }
    if (!first.hitsOnce) return all;
    return deepest == null ? const [] : [deepest];
  }
}
