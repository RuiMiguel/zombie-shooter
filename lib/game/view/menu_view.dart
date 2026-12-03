import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

/// The start screen: the title and a button to begin a run.
class MenuView extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.appTitle,
                style: Theme.of(context).textTheme.displayMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                // Focused at once, so Enter or Space starts the game.
                autofocus: true,
                onPressed: () => context.read<GameCubit>().start(),
                child: Text(l10n.startGame),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
