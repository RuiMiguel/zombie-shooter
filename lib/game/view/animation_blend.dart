import 'dart:math' as math;

import 'package:zombie_shooter/game/simulation/zombie.dart';

/// Seconds the flinch takes to fade in and out at either end of the reaction,
/// so the walk does not snap into it.
const hitBlendEdge = 0.06;

/// How much of the flinch (0 to 1) to show for a zombie whose reaction has
/// [hitTimer] seconds left; the walk gets the rest.
///
/// It fades in over [hitBlendEdge] after the hit, holds, and fades out over
/// [hitBlendEdge] before the reaction ends.
double hitBlendFor(double hitTimer) {
  if (hitTimer <= 0) return 0;
  final elapsed = Zombie.hitReaction - hitTimer;
  final nearestEdge = math.min(elapsed, hitTimer);
  return (nearestEdge / hitBlendEdge).clamp(0, 1);
}

/// Seconds the fall takes to fade in once a zombie dies, so the walk does not
/// snap into it.
const dieBlendEdge = 0.08;

/// How much of the fall (0 to 1) to show for a dead zombie that has
/// [deathTimer] seconds left; the walk gets the rest.
double dieBlendFor(double deathTimer) {
  final elapsed = Zombie.deathDuration - deathTimer;
  return (elapsed / dieBlendEdge).clamp(0, 1);
}
