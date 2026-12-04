import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/view/fps_counter.dart';

void main() {
  group('FpsCounter', () {
    test('measures frames per second twice a second', () {
      final counter = FpsCounter();
      expect(counter.fps.value, 0);
      // 32 frames of 1/64 s are exactly half a second, so 64 fps.
      for (var i = 0; i < 32; i++) {
        counter.tick(1 / 64);
      }
      expect(counter.fps.value, 64);
    });

    test('keeps the last value until the next half second is full', () {
      final counter = FpsCounter();
      for (var i = 0; i < 32; i++) {
        counter.tick(1 / 64);
      }
      counter.tick(1 / 64);
      expect(counter.fps.value, 64);
    });

    test('a slow device reads low', () {
      final counter = FpsCounter();
      // Four frames of 0.125 s are half a second: 8 fps.
      for (var i = 0; i < 4; i++) {
        counter.tick(0.125);
      }
      expect(counter.fps.value, 8);
    });
  });
}
