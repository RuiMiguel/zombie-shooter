import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/frame_clock.dart';

void main() {
  group('FrameClock', () {
    late FrameClock clock;

    setUp(() {
      clock = FrameClock();
    });

    test('passes a normal frame delta through', () {
      expect(clock.advance(1 / 60), closeTo(1 / 60, 1e-12));
    });

    test('skips a zero delta', () {
      expect(clock.advance(0), 0);
    });

    test('skips a negative delta', () {
      expect(clock.advance(-0.5), 0);
    });

    test('clamps a long frame to the maximum step', () {
      expect(clock.advance(3), FrameClock.maxStep);
    });

    test('drops the first frame after resuming', () {
      clock.markResumed();
      expect(clock.advance(5), 0);
      expect(clock.advance(1 / 60), closeTo(1 / 60, 1e-12));
    });

    test('drops only one frame per resume', () {
      clock
        ..markResumed()
        ..advance(1);
      expect(clock.advance(0.05), 0.05);
    });
  });
}
