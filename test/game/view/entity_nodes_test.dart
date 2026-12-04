import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/wall.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';
import 'package:zombie_shooter/game/view/entity_nodes.dart';

void main() {
  group('syncPlayerNode', () {
    test('copies x and z and stands the capsule on the ground', () {
      final node = Node();
      syncPlayerNode(node, Player(x: 3, z: -4));
      final position = node.position;
      expect(position.x, 3);
      expect(position.z, -4);
      expect(position.y, playerCapsuleHeight / 2 + Player.radius);
    });

    test('turns the node to the player heading', () {
      final node = Node();
      final player = Player()..heading = math.pi / 2;
      syncPlayerNode(node, player);
      final facing = node.localTransform.transformed3(Vector3(0, 0, 1))
        ..sub(node.position);
      expect(facing.x, closeTo(1, 1e-6));
      expect(facing.z, closeTo(0, 1e-6));
    });

    test('follows the player as it moves', () {
      final node = Node();
      final player = Player();
      syncPlayerNode(node, player);
      player
        ..x = 5
        ..z = 6;
      syncPlayerNode(node, player);
      expect(node.position.x, 5);
      expect(node.position.z, 6);
    });
  });

  group('syncWallNode', () {
    test('stands the wall on the ground at its position', () {
      final node = Node();
      syncWallNode(node, const Wall(x: 4, z: -3, halfWidth: 2, halfDepth: 1));
      final position = node.position;
      expect(position.x, 4);
      expect(position.z, -3);
      expect(position.y, wallHeight / 2);
    });
  });

  group('syncZombieNode', () {
    test('stands the zombie on the ground at its position', () {
      final node = Node();
      syncZombieNode(node, Zombie(x: -2, z: 7));
      final position = node.position;
      expect(position.x, -2);
      expect(position.z, 7);
      expect(position.y, ZombieType.basic.height / 2 + ZombieType.basic.radius);
    });

    test('turns the node to the zombie heading', () {
      final node = Node();
      final zombie = Zombie(x: 5, z: 0)..chase(0, 0, 0.1);
      syncZombieNode(node, zombie);
      // The node's transform carries the model's +Z (its front) to the heading.
      final facing = node.localTransform.transformed3(Vector3(0, 0, 1))
        ..sub(node.position);
      expect(facing.x, closeTo(-1, 1e-6));
      expect(facing.z, closeTo(0, 1e-6));
    });
  });

  group('ZombieNodes', () {
    test('adds, moves and removes one node per zombie', () {
      final added = <Node>[];
      final removed = <Node>[];
      final nodes = ZombieNodes(
        create: (_) => Node(),
        onAdd: added.add,
        onRemove: removed.add,
        place: syncZombieNode,
      );
      final a = Zombie(x: 1, z: 1);
      final b = Zombie(x: 2, z: 2);
      nodes.sync([a, b]);
      expect(added, hasLength(2));
      a.x = 5;
      nodes.sync([a]);
      expect(removed, hasLength(1));
      expect(added.first.position.x, 5);
      expect(nodes.length, 1);
    });
  });
}
