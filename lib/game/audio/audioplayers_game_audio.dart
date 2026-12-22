// coverage:ignore-file
// Plays real sound through the `audioplayers` package, which needs a platform
// audio engine and cannot run under `flutter test`.
import 'dart:async';
import 'dart:developer';

import 'package:audioplayers/audioplayers.dart';
import 'package:zombie_shooter/game/audio/game_audio.dart';
import 'package:zombie_shooter/game/simulation/hittable.dart';

/// The real [GameAudio]: the files in `assets/audio/` (see
/// `tools/audio/make_sounds.py`) played with `audioplayers`.
///
/// One player per sound. The players are created on first use, because
/// creating one talks to the platform and the app may not be ready yet when
/// this object is built. A failure to play (no audio device, a browser that
/// blocks sound until the first tap) is logged and never reaches the game.
class AudioPlayersGameAudio implements GameAudio {
  static const _shootVolume = 0.5;
  static const _hitVolume = 0.9;
  static const _musicVolume = 0.35;

  late final AudioPlayer _shot = _effectPlayer();
  final Map<HitSound, AudioPlayer> _hitPlayers = {};
  late final AudioPlayer _music = _musicPlayer();

  /// By default every player takes the audio focus when it starts, and Android
  /// then stops whoever had it: a shot would silence the music. Mixing with
  /// others, no player takes the focus from another.
  static final AudioContext _mixing = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  AudioPlayer _player() {
    // Nothing shows how far a sound has played, and by default every playing
    // player asks the platform for its position on every frame.
    final player = AudioPlayer()..positionUpdater = null;
    _run(() => player.setAudioContext(_mixing));
    return player;
  }

  // Effects use low-latency mode so a shot sounds the moment it is fired.
  AudioPlayer _effectPlayer() {
    final player = _player();
    unawaited(player.setPlayerMode(PlayerMode.lowLatency));
    // Keeps the sound loaded when stopped, ready to play again.
    _run(() => player.setReleaseMode(ReleaseMode.stop));
    return player;
  }

  AudioPlayer _musicPlayer() {
    final player = _player();
    unawaited(player.setReleaseMode(ReleaseMode.loop));
    return player;
  }

  @override
  void shoot() => _replay(() => _shot, 'shoot.wav', _shootVolume);

  @override
  void hit(HitSound sound) {
    final file = switch (sound) {
      HitSound.zombieHit => 'hit_zombie.wav',
      HitSound.wallHit => 'hit_wall.wav',
      HitSound.playerHurt => 'hurt.wav',
    };
    // One player per sound, so a bite never cuts off a bullet hit.
    _replay(
      () => _hitPlayers.putIfAbsent(sound, _effectPlayer),
      file,
      _hitVolume,
    );
  }

  @override
  void startMusic() => _play(() => _music, 'music.wav', _musicVolume);

  @override
  void pauseMusic() => _run(() => _music.pause());

  @override
  void resumeMusic() => _run(() => _music.resume());

  @override
  void stopMusic() => _run(() => _music.stop());

  // The player is fetched inside the guarded call, so creating it can fail
  // safely too.
  void _play(AudioPlayer Function() player, String file, double volume) {
    _run(() => player().play(AssetSource('audio/$file'), volume: volume));
  }

  // A low-latency player is never told that its sound ended, so playing it
  // again only resumes the finished sound. Stopping it first starts over.
  void _replay(AudioPlayer Function() player, String file, double volume) {
    _run(() async {
      final effect = player();
      await effect.stop();
      await effect.play(AssetSource('audio/$file'), volume: volume);
    });
  }

  /// Runs [action] without waiting for it, and logs instead of throwing.
  void _run(Future<void> Function() action) {
    unawaited(_guarded(action));
  }

  Future<void> _guarded(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error, stackTrace) {
      log('audio failed: $error', stackTrace: stackTrace);
    }
  }
}
