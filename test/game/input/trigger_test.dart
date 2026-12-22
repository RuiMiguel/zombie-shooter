import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/input/trigger.dart';

void main() {
  group('Trigger', () {
    test('has no direction until dragged past the dead zone', () {
      final trigger = Trigger()
        ..press()
        ..aimAt(0.1, 0.1);
      expect(trigger.direction, isNull);
      trigger.aimAt(0, -0.5);
      expect(trigger.direction, (x: 0.0, z: -1.0));
      trigger.aimAt(0, 0);
      expect(trigger.direction, (x: 0.0, z: -1.0));
    });

    test('keeps a flick until it fires, and a new press forgets it', () {
      final trigger = Trigger()
        ..press()
        ..aimAt(1, 0)
        ..release();
      expect(trigger.consume(), isTrue);
      expect(trigger.direction, (x: 1.0, z: 0.0));
      trigger.press();
      expect(trigger.direction, isNull);
    });

    test('fires while held', () {
      final trigger = Trigger()..press();
      expect(trigger.consume(), isTrue);
      expect(trigger.consume(), isTrue);
      trigger.release();
      expect(trigger.consume(), isFalse);
    });

    test('a press released before the next frame fires once', () {
      final trigger = Trigger()
        ..press()
        ..release();
      expect(trigger.consume(), isTrue);
      expect(trigger.consume(), isFalse);
    });
  });
}
