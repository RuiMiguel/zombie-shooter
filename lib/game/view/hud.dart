import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

/// Score and health, drawn over the scene.
///
/// It rebuilds only when the score or health change (a few times a second at
/// most), never per frame.
class Hud extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final score = context.select<GameCubit, int>((cubit) => cubit.state.score);
    final health = context.select<GameCubit, int>(
      (cubit) => cubit.state.health,
    );
    final style = Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: Colors.white);
    return BlocListener<GameCubit, GameState>(
      // Say it when the player is hurt. Hits come at most every half second.
      listenWhen: (previous, current) => current.health < previous.health,
      listener: (context, state) => unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          l10n.healthLabel(state.health),
          Directionality.of(context),
        ),
      ),
      child: SafeArea(
        child: Align(
          alignment: Alignment.topLeft,
          // A dark backing keeps the text readable over any part of the scene.
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              // One node, so a screen reader reads score and health together.
              child: MergeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.scoreLabel(score), style: style),
                    Text(l10n.healthLabel(health), style: style),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
