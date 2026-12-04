import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/audio/game_audio.dart';
import 'package:zombie_shooter/game/simulation/hittable.dart';

void main() {
  group('SilentAudio', () {
    test('accepts every call and plays nothing', () {
      const SilentAudio()
        ..shoot()
        ..hit(HitSound.zombieHit)
        ..startMusic()
        ..pauseMusic()
        ..resumeMusic()
        ..stopMusic();
    });
  });
}
