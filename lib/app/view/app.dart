import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/audio/game_audio.dart';
import 'package:zombie_shooter/game/view/game_page.dart';
import 'package:zombie_shooter/game/view/game_view.dart';
import 'package:zombie_shooter/game/view/scene_factory.dart';
import 'package:zombie_shooter/game/view/zombie_style.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

class App extends StatelessWidget {
  /// [sceneBuilder] defaults to the real 3D scene; tests pass a fake.
  const new({
    super.key,
    this.sceneBuilder = buildGameScene,
    this.audio = const SilentAudio(),
  });

  final SceneWidgetBuilder sceneBuilder;

  /// The sounds. The app's entry points pass the real one; tests keep the
  /// silent default.
  final GameAudio audio;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: buildZombieTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: GamePage(sceneBuilder: sceneBuilder, audio: audio),
    );
  }
}
