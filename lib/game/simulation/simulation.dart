import 'dart:math' as math;

import 'package:zombie_shooter/game/simulation/input_snapshot.dart';
import 'package:zombie_shooter/game/simulation/player.dart';

/// Side length of the square arena, in world units (1 unit = 1 meter).
const arenaSize = 30.0;

/// All game rules and gameplay state, in plain Dart.
///
/// This file never imports Flutter or the 3D engine, so every rule can be unit
/// tested without a GPU. The view layer calls [step] once per frame and copies
/// the resulting positions onto scene nodes.
class Simulation {
  new({Player? player}) : player = player ?? Player();

  final Player player;

  /// How far from the arena center the player's center may go.
  static const double _limit = arenaSize / 2 - Player.radius;

  /// Advances the world by [dt] seconds using [input].
  void step(double dt, InputSnapshot input) {
    _movePlayer(dt, input);
  }

  void _movePlayer(double dt, InputSnapshot input) {
    var dx = input.moveX;
    var dz = input.moveZ;
    // Two keys held at once give length ~1.41; limit it so diagonals are not
    // faster. A short vector (a half-pushed stick) is kept as is.
    final length = math.sqrt(dx * dx + dz * dz);
    if (length > 1) {
      dx /= length;
      dz /= length;
    }
    player
      ..x = (player.x + dx * Player.speed * dt).clamp(-_limit, _limit)
      ..z = (player.z + dz * Player.speed * dt).clamp(-_limit, _limit);
  }
}
