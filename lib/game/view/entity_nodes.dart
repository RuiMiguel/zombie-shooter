import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';

/// Length of the straight middle of the player's capsule body. The total
/// height is this plus twice [Player.radius].
const playerCapsuleHeight = 1.0;

/// Height above the ground at which projectiles fly (about chest height).
const projectileHeight = 1.0;

/// Copies the player's simulation position onto its scene [node].
///
/// The simulation is 2D (x, z). Y is a rendering concern: the capsule stands on
/// the ground, so its center is half its total height up.
void syncPlayerNode(Node node, Player player) {
  const centerY = playerCapsuleHeight / 2 + Player.radius;
  // Assign through the setter: the `position` getter returns a copy.
  node.position = Vector3(player.x, centerY, player.z);
}

/// Copies a projectile's simulation position onto its scene [node].
void syncProjectileNode(Node node, Projectile projectile) {
  node.position = Vector3(projectile.x, projectileHeight, projectile.z);
}

/// Keeps one scene node per live projectile.
///
/// Projectiles come and go while the game runs. Each frame [sync] adds a node
/// for every new projectile and removes the node of every projectile the
/// simulation dropped. Adding and removing is delegated to [onAdd] and
/// [onRemove] (the real scene's `add` and `remove`), and [create] builds the
/// node, so this logic needs no GPU and can be tested on its own.
class ProjectileNodes {
  new({required this.create, required this.onAdd, required this.onRemove});

  final Node Function() create;
  final void Function(Node node) onAdd;
  final void Function(Node node) onRemove;

  final Map<Projectile, Node> _nodes = {};

  /// Number of projectile nodes currently in the scene.
  int get length => _nodes.length;

  void sync(Iterable<Projectile> live) {
    final liveSet = live.toSet();
    _nodes.keys
        .where((projectile) => !liveSet.contains(projectile))
        .toList()
        .forEach((projectile) => onRemove(_nodes.remove(projectile)!));

    for (final projectile in live) {
      final node = _nodes.putIfAbsent(projectile, () {
        final created = create();
        onAdd(created);
        return created;
      });
      syncProjectileNode(node, projectile);
    }
  }
}
