import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/view/health_bar.dart';
import 'package:zombie_shooter/game/view/zombie_style.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

/// Score and health.
///
/// It rebuilds only when the score or health change (a few times a second at
/// most), never per frame.
class Hud extends StatelessWidget {
  const new({this.maxWidth = 260, super.key});

  /// How wide the panel may grow.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final score = context.select<GameCubit, int>((cubit) => cubit.state.score);
    final health = context.select<GameCubit, int>(
      (cubit) => cubit.state.health,
    );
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
        bottom: false,
        child: Align(
          alignment: Alignment.topLeft,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            // A dark backing keeps it readable over any part of the scene.
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ZombieColors.panel,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: ZombieColors.blood, width: 1.5),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                // One node, so a screen reader reads score and health
                // together.
                child: MergeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.scoreLabel(score),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: ZombieColors.bone,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          shadows: const [
                            Shadow(color: ZombieColors.blood, blurRadius: 8),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.heart_broken,
                            color: ZombieColors.freshBlood,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: HealthBar(
                              health: health,
                              maxHealth: Player.maxHealth,
                              label: l10n.healthLabel(health),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
