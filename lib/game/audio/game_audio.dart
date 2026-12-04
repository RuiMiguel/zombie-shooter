import 'package:zombie_shooter/game/simulation/hittable.dart';

/// The game's sounds, as the game sees them: a few things to play, and nothing
/// about how. The real one plays files (`AudioPlayersGameAudio`); tests and
/// the default use [SilentAudio], so no test needs a sound device.
abstract interface class GameAudio {
  /// The player fired a shot.
  void shoot();

  /// Something was hit and made [sound].
  void hit(HitSound sound);

  /// Starts the background music from the beginning, looping.
  void startMusic();

  /// Pauses the music where it is (the game is paused).
  void pauseMusic();

  /// Continues paused music.
  void resumeMusic();

  /// Stops the music (the run ended).
  void stopMusic();
}

/// Plays nothing. The default, so a [GameAudio] is never required.
class SilentAudio implements GameAudio {
  const new();

  @override
  void shoot() {}

  @override
  void hit(HitSound sound) {}

  @override
  void startMusic() {}

  @override
  void pauseMusic() {}

  @override
  void resumeMusic() {}

  @override
  void stopMusic() {}
}
