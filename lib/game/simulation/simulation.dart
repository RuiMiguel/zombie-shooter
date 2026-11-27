import 'dart:collection';
import 'dart:math' as math;

import 'package:zombie_shooter/game/simulation/aiming.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';

/// Side length of the square arena, in world units (1 unit = 1 meter).
const arenaSize = 30.0;

/// All game rules and gameplay state, in plain Dart.
///
/// This file never imports Flutter or the 3D engine, so every rule can be unit
/// tested without a GPU. The view layer calls [step] once per frame and copies
/// the resulting positions onto scene nodes.
class Simulation {
  /// `autoAimTargets` lists where auto-aim may shoot (the zombies). It is a
  /// callback so the simulation always reads the current positions.
  new({Player? player, this._autoAimTargets = _noTargets})
    : player = player ?? Player();

  static Iterable<GroundPoint> _noTargets() => const [];

  /// Seconds between shots.
  static const fireCooldown = 0.25;

  /// How far auto-aim looks for a target, in world units.
  static const autoAimRange = 15.0;

  final Player player;
  final Iterable<GroundPoint> Function() _autoAimTargets;

  final List<Projectile> _projectiles = [];
  late final List<Projectile> projectiles = UnmodifiableListView(_projectiles);

  double _cooldown = 0;

  /// How far from the arena center the player's center may go.
  static const double _limit = arenaSize / 2 - Player.radius;

  /// Advances the world by [dt] seconds using [input].
  void step(double dt, InputSnapshot input) {
    _movePlayer(dt, input);
    _advanceProjectiles(dt);
    _fire(dt, input);
  }

  void _advanceProjectiles(double dt) {
    for (final projectile in _projectiles) {
      projectile.advance(dt);
    }
    _projectiles.removeWhere((p) => p.isExpired || p.isOutside(arenaSize / 2));
  }

  void _fire(double dt, InputSnapshot input) {
    _cooldown = math.max(0, _cooldown - dt);
    if (!input.firing || _cooldown > 0) return;

    final from = (x: player.x, z: player.z);
    final target = input.autoAim
        ? nearestTarget(from, _autoAimTargets(), range: autoAimRange)
        : input.aim;
    if (target == null) return;

    final dx = target.x - from.x;
    final dz = target.z - from.z;
    final distance = math.sqrt(dx * dx + dz * dz);
    // Aiming at the player's own position has no direction.
    if (distance == 0) return;

    _projectiles.add(
      Projectile(
        x: from.x,
        z: from.z,
        velocityX: dx / distance * Projectile.speed,
        velocityZ: dz / distance * Projectile.speed,
      ),
    );
    _cooldown = fireCooldown;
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
