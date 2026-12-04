import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';
import 'package:zombie_shooter/game/view/animation_blend.dart';

void main() {
  group('hitBlendFor', () {
    test('is zero when the zombie is not reeling', () {
      expect(hitBlendFor(0), 0);
    });

    test('starts at zero the moment of the hit and fades in', () {
      expect(hitBlendFor(Zombie.hitReaction), 0);
      expect(
        hitBlendFor(Zombie.hitReaction - hitBlendEdge / 2),
        closeTo(0.5, 1e-9),
      );
    });

    test('holds in the middle', () {
      expect(hitBlendFor(Zombie.hitReaction / 2), 1);
    });

    test('fades out at the end', () {
      expect(hitBlendFor(hitBlendEdge / 2), closeTo(0.5, 1e-9));
      expect(hitBlendFor(hitBlendEdge * 2), 1);
    });
  });

  group('dieBlendFor', () {
    test('starts at zero the moment of death and fades in', () {
      expect(dieBlendFor(Zombie.deathDuration), 0);
      expect(
        dieBlendFor(Zombie.deathDuration - dieBlendEdge / 2),
        closeTo(0.5, 1e-9),
      );
    });

    test('is complete for the rest of the time on the ground', () {
      expect(dieBlendFor(Zombie.deathDuration / 2), 1);
      expect(dieBlendFor(0), 1);
    });
  });
}
