import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

/// A pause control for people who cannot use Esc or P (touch, switch access,
/// screen readers). Its tap target is the 48 dp the guidelines ask for.
class PauseButton extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: IconButton.filledTonal(
          tooltip: context.l10n.pauseGame,
          onPressed: () => context.read<GameCubit>().pause(),
          icon: const Icon(Icons.pause),
        ),
      ),
    );
  }
}
