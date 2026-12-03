import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

/// Shown after the player dies: the final score, and Restart and Menu actions.
class GameOverView extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final score = context.select<GameCubit, int>((cubit) => cubit.state.score);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // A live region is announced as soon as it appears, so a screen
              // reader tells the player the run has ended.
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(l10n.gameOverTitle, style: textTheme.displayMedium),
              ),
              const SizedBox(height: 12),
              Text(l10n.finalScoreLabel(score), style: textTheme.titleLarge),
              const SizedBox(height: 24),
              FilledButton(
                autofocus: true,
                onPressed: () => context.read<GameCubit>().start(),
                child: Text(l10n.playAgain),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.read<GameCubit>().toMenu(),
                child: Text(l10n.backToMenu),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
