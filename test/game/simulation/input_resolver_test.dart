import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/input_resolver.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';

void main() {
  group('InputResolver', () {
    late InputResolver resolver;

    setUp(() {
      resolver = InputResolver();
    });

    InputSnapshot resolve({
      double keyboardX = 0,
      double keyboardZ = 0,
      double stickX = 0,
      double stickZ = 0,
      bool mouseFiring = false,
      bool shootButton = false,
      ({double x, double z})? shootDirection,
      ({double x, double z})? aim,
      ({double x, double z}) player = (x: 0.0, z: 0.0),
    }) {
      return resolver.resolve(
        keyboardX: keyboardX,
        keyboardZ: keyboardZ,
        stickX: stickX,
        stickZ: stickZ,
        mouseFiring: mouseFiring,
        shootButton: shootButton,
        shootDirection: shootDirection,
        aim: aim,
        player: player,
      );
    }

    test('is idle with no input', () {
      final snapshot = resolve();
      expect(snapshot.moveX, 0);
      expect(snapshot.moveZ, 0);
      expect(snapshot.firing, isFalse);
      expect(snapshot.aim, isNull);
      expect(snapshot.walkTo, isNull);
    });

    test('adds keyboard and stick movement', () {
      final snapshot = resolve(keyboardX: 1, stickX: 0.5, stickZ: -1);
      expect(snapshot.moveX, 1.5);
      expect(snapshot.moveZ, -1);
    });

    test('a held mouse button fires at the aim point', () {
      final snapshot = resolve(mouseFiring: true, aim: (x: 3.0, z: 4.0));
      expect(snapshot.firing, isTrue);
      expect(snapshot.aim, (x: 3.0, z: 4.0));
    });

    test('the dragged shoot button aims that way from the player', () {
      final snapshot = resolve(
        shootButton: true,
        shootDirection: (x: 0.0, z: -1.0),
        player: (x: 2.0, z: 5.0),
      );
      expect(snapshot.firing, isTrue);
      expect(snapshot.aim, (x: 2.0, z: 4.0));
    });

    test('the shoot button without a drag fires with no aim', () {
      final snapshot = resolve(shootButton: true);
      expect(snapshot.firing, isTrue);
      expect(snapshot.aim, isNull);
    });

    test('the mouse wins when both are down', () {
      final snapshot = resolve(
        mouseFiring: true,
        aim: (x: 3.0, z: 4.0),
        shootButton: true,
        shootDirection: (x: 1.0, z: 0.0),
      );
      expect(snapshot.aim, (x: 3.0, z: 4.0));
    });

    group('walk target', () {
      test('is passed on until reached', () {
        resolver.walkTo((x: 5.0, z: 0.0));
        expect(resolve().walkTo, (x: 5.0, z: 0.0));
        expect(resolve(player: (x: 2.0, z: 0.0)).walkTo, (x: 5.0, z: 0.0));
      });

      test('clears on arrival', () {
        resolver.walkTo((x: 5.0, z: 0.0));
        expect(resolve(player: (x: 5.0, z: 0.0)).walkTo, isNull);
        expect(resolve().walkTo, isNull);
      });

      test('clears when the player steers by hand', () {
        resolver.walkTo((x: 5.0, z: 0.0));
        expect(resolve(keyboardZ: 1).walkTo, isNull);
        expect(resolve().walkTo, isNull);
      });

      test('can be cleared directly', () {
        resolver
          ..walkTo((x: 5.0, z: 0.0))
          ..walkTo(null);
        expect(resolve().walkTo, isNull);
      });
    });
  });
}
