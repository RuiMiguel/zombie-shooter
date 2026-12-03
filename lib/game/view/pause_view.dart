import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

/// Shown over the frozen game while it is paused.
class PauseView extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ColoredBox(
      color: Colors.black54,
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.pausedTitle,
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(color: Colors.white),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                autofocus: true,
                onPressed: () => context.read<GameCubit>().resume(),
                child: Text(l10n.resumeGame),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.read<GameCubit>().toMenu(),
                child: Text(
                  l10n.backToMenu,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
