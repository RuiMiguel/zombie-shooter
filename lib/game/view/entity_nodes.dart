import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';
import 'package:zombie_shooter/game/simulation/wall.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';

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
  node
    ..position = Vector3(player.x, centerY, player.z)
    ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), player.heading);
}

/// Copies a projectile's simulation position onto its scene [node].
void syncProjectileNode(Node node, Projectile projectile) {
  node.position = Vector3(projectile.x, projectileHeight, projectile.z);
}

/// Height of the walls: taller than the bullets fly ([projectileHeight]), so
/// a wall visibly stops a shot.
const wallHeight = 2.0;

/// Places a wall's scene [node]. Walls never move, so this runs once.
void syncWallNode(Node node, Wall wall) {
  node.position = Vector3(wall.x, wallHeight / 2, wall.z);
}

/// Copies a zombie's simulation position onto its scene [node]. Like the
/// player, a zombie is a capsule standing on the ground; its size depends on
/// its type.
void syncZombieNode(Node node, Zombie zombie) {
  final centerY = zombie.type.height / 2 + zombie.type.radius;
  node
    ..position = Vector3(zombie.x, centerY, zombie.z)
    ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), zombie.heading);
}

/// One scene node per live projectile.
typedef ProjectileNodes = EntityNodes<Projectile>;

/// One scene node per live zombie.
typedef ZombieNodes = EntityNodes<Zombie>;

/// Keeps one scene node per live entity of type [T].
///
/// Entities (bullets, zombies) come and go while the game runs. Each frame
/// [sync] adds a node for every new entity and removes the node of every entity
/// the simulation dropped. Adding and removing is delegated to [onAdd] and
/// [onRemove] (the real scene's `add` and `remove`), [create] builds the node
/// and [place] positions it, so this logic needs no GPU and can be tested on
/// its own.
class EntityNodes<T extends Object> {
  new({
    required this.create,
    required this.onAdd,
    required this.onRemove,
    required this.place,
  });

  /// Positions a node from the entity's simulation state.
  final void Function(Node node, T entity) place;

  /// Builds the node for a new `entity`.
  final Node Function(T entity) create;
  final void Function(Node node) onAdd;
  final void Function(Node node) onRemove;

  final Map<T, Node> _nodes = {};

  /// Number of nodes currently in the scene.
  int get length => _nodes.length;

  void sync(Iterable<T> live) {
    final liveSet = live.toSet();
    _nodes.keys
        .where((entity) => !liveSet.contains(entity))
        .toList()
        .forEach((entity) => onRemove(_nodes.remove(entity)!));

    for (final entity in live) {
      final node = _nodes.putIfAbsent(entity, () {
        final created = create(entity);
        onAdd(created);
        return created;
      });
      place(node, entity);
    }
  }
}
