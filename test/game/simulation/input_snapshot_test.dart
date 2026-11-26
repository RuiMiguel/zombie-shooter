import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';

void main() {
  group('InputSnapshot', () {
    test('defaults to no movement', () {
      const input = InputSnapshot(moveX: 1);
      expect(input.moveX, 1);
      expect(input.moveZ, 0);
    });

    test('idle is no movement', () {
      expect(InputSnapshot.idle.moveX, 0);
      expect(InputSnapshot.idle.moveZ, 0);
    });
  });
}
