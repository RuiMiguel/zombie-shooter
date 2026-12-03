import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';
import 'package:zombie_shooter/game/view/entity_nodes.dart';

void main() {
  group('syncProjectileNode', () {
    test('copies the position at projectile height', () {
      final node = Node();
      syncProjectileNode(
        node,
        Projectile(x: 3, z: -2, velocityX: 0, velocityZ: 0),
      );
      expect(node.position.x, 3);
      expect(node.position.z, -2);
      expect(node.position.y, projectileHeight);
    });
  });

  group('ProjectileNodes', () {
    late List<Node> added;
    late List<Node> removed;
    late ProjectileNodes nodes;

    Projectile shot(double x) =>
        Projectile(x: x, z: 0, velocityX: 0, velocityZ: 0);

    setUp(() {
      added = [];
      removed = [];
      nodes = ProjectileNodes(
        create: (_) => Node(),
        onAdd: added.add,
        onRemove: removed.add,
        place: syncProjectileNode,
      );
    });

    test('adds one node per new projectile', () {
      nodes.sync([shot(1), shot(2)]);
      expect(added, hasLength(2));
      expect(nodes.length, 2);
    });

    test('positions each node at its projectile', () {
      final projectile = shot(7);
      nodes.sync([projectile]);
      expect(added.single.position.x, 7);
      projectile.x = 9;
      nodes.sync([projectile]);
      expect(added.single.position.x, 9);
    });

    test('does not add a node twice for the same projectile', () {
      final projectile = shot(1);
      nodes
        ..sync([projectile])
        ..sync([projectile]);
      expect(added, hasLength(1));
    });

    test('removes the node of a projectile that disappeared', () {
      final a = shot(1);
      final b = shot(2);
      nodes.sync([a, b]);
      final nodeOfA = added.first;
      nodes.sync([b]);
      expect(removed, [nodeOfA]);
      expect(nodes.length, 1);
    });

    test('removes everything when no projectiles remain', () {
      nodes
        ..sync([shot(1), shot(2)])
        ..sync(const []);
      expect(removed, hasLength(2));
      expect(nodes.length, 0);
    });
  });
}
