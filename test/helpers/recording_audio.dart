import 'package:zombie_shooter/game/audio/game_audio.dart';
import 'package:zombie_shooter/game/simulation/hittable.dart';

/// A [GameAudio] that plays nothing and remembers what it was asked to play,
/// in order, as method names.
class RecordingAudio implements GameAudio {
  final List<String> calls = [];

  @override
  void shoot() => calls.add('shoot');

  @override
  void hit(HitSound sound) => calls.add('hit:${sound.name}');

  @override
  void startMusic() => calls.add('startMusic');

  @override
  void pauseMusic() => calls.add('pauseMusic');

  @override
  void resumeMusic() => calls.add('resumeMusic');

  @override
  void stopMusic() => calls.add('stopMusic');
}
