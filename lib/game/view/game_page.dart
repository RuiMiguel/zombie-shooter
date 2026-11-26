import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/view/game_view.dart';

/// Provides the [GameCubit] and shows the [GameView].
class GamePage extends StatelessWidget {
  const new({required this.sceneBuilder, super.key});

  final SceneWidgetBuilder sceneBuilder;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GameCubit(),
      child: GameView(sceneBuilder: sceneBuilder),
    );
  }
}
