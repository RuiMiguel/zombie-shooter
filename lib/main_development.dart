import 'package:zombie_shooter/app/app.dart';
import 'package:zombie_shooter/bootstrap.dart';
import 'package:zombie_shooter/game/audio/audioplayers_game_audio.dart';

Future<void> main() async {
  await bootstrap(() => App(audio: AudioPlayersGameAudio()));
}
