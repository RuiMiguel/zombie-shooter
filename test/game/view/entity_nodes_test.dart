import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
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
}
