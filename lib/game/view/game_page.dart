import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/audio/game_audio.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/view/game_over_view.dart';
import 'package:zombie_shooter/game/view/game_view.dart';
import 'package:zombie_shooter/game/view/menu_view.dart';

/// Provides the [GameCubit] and shows the screen for the current status.
class GamePage extends StatelessWidget {
  const new({
    required this.sceneBuilder,
    this.audio = const SilentAudio(),
    super.key,
  });

  final SceneWidgetBuilder sceneBuilder;
  final GameAudio audio;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GameCubit(),
      child: _Screens(sceneBuilder: sceneBuilder, audio: audio),
    );
  }
}

class _Screens extends StatelessWidget {
  const new({required this.sceneBuilder, required this.audio});

  final SceneWidgetBuilder sceneBuilder;
  final GameAudio audio;

  @override
  Widget build(BuildContext context) {
    final status = context.select<GameCubit, GameStatus>(
      (cubit) => cubit.state.status,
    );
    // Leaving `playing` removes the GameView, and entering it builds a new one,
    // so every run starts with a fresh simulation and scene.
    return switch (status) {
      GameStatus.menu => const MenuView(),
      GameStatus.playing ||
      GameStatus.paused => GameView(sceneBuilder: sceneBuilder, audio: audio),
      GameStatus.gameOver => const GameOverView(),
    };
  }
}
