import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/simulation/player.dart';

/// Length of the straight middle of the player's capsule body. The total
/// height is this plus twice [Player.radius].
const playerCapsuleHeight = 1.0;

/// Copies the player's simulation position onto its scene [node].
///
/// The simulation is 2D (x, z). Y is a rendering concern: the capsule stands on
/// the ground, so its center is half its total height up.
void syncPlayerNode(Node node, Player player) {
  const centerY = playerCapsuleHeight / 2 + Player.radius;
  // Assign through the setter: the `position` getter returns a copy.
  node.position = Vector3(player.x, centerY, player.z);
}
