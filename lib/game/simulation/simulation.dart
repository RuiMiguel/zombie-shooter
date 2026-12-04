import 'dart:collection';
import 'dart:math' as math;

import 'package:zombie_shooter/game/simulation/aiming.dart';
import 'package:zombie_shooter/game/simulation/collisions.dart';
import 'package:zombie_shooter/game/simulation/hittable.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';
import 'package:zombie_shooter/game/simulation/simulation_event.dart';
import 'package:zombie_shooter/game/simulation/spawner.dart';
import 'package:zombie_shooter/game/simulation/wall.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';

/// Side length of the square arena, in world units (1 unit = 1 meter).
const arenaSize = 30.0;

/// The walls of the arena, clear of the player's start at the center.
const arenaWalls = <Wall>[
  Wall(x: -7, z: 5, halfWidth: 3, halfDepth: 0.5),
  Wall(x: 7, z: -5, halfWidth: 3, halfDepth: 0.5),
  Wall(x: 6, z: 7, halfWidth: 0.5, halfDepth: 2.5),
  Wall(x: -6, z: -7, halfWidth: 0.5, halfDepth: 2.5),
];

/// All game rules and gameplay state, in plain Dart.
///
/// This file never imports Flutter or the 3D engine, so every rule can be unit
/// tested without a GPU. The view layer calls [step] once per frame and copies
/// the resulting positions onto scene nodes.
class Simulation {
  /// `spawner` adds zombies over time; without one the world only holds the
  /// `zombies` given here. `onEvent` hears about kills, hits and death.
  new({
    Player? player,
    this._spawner,
    Iterable<Zombie> zombies = const [],
    Iterable<Wall> walls = const [],
    this.onEvent,
  }) : player = player ?? Player(),
       walls = List.unmodifiable(walls) {
    _zombies.addAll(zombies);
  }

  /// Seconds between shots.
  static const fireCooldown = 0.25;

  /// How far auto-aim looks for a target, in world units.
  static const autoAimRange = 15.0;

  final Player player;

  /// Static walls: bullets stop at them and characters cannot enter them.
  final List<Wall> walls;
  final Spawner? _spawner;
  final void Function(SimulationEvent event)? onEvent;

  final List<Projectile> _projectiles = [];
  late final List<Projectile> projectiles = UnmodifiableListView(_projectiles);

  final List<Zombie> _zombies = [];
  late final List<Zombie> zombies = UnmodifiableListView(_zombies);

  /// Zombies that were just killed. They take no part in the rules; they stay
  /// for `Zombie.deathDuration` so the view can show them fall.
  final List<Zombie> _corpses = [];
  late final List<Zombie> corpses = UnmodifiableListView(_corpses);

  double _cooldown = 0;
  static const _collisions = Collisions();

  /// True once the player has died. [step] does nothing after that.
  bool get isOver => player.health <= 0;

  /// How far from the arena center the player's center may go.
  static const double _limit = arenaSize / 2 - Player.radius;

  /// Advances the world by [dt] seconds using [input].
  void step(double dt, InputSnapshot input) {
    if (isOver) return;
    player.tick(dt);
    _tickCorpses(dt);
    _movePlayer(dt, input);
    _advanceProjectiles(dt);
    _fire(dt, input);
    _moveZombies(dt);
    // Before the walls rule, so a zombie pushed into a wall is pushed back out.
    _collisions.separate(_zombies);
    _spawn(dt);
    _collide();
  }

  /// Everything that can be hit, in one list for [Collisions].
  Iterable<Hittable> get _hittables => [
    player,
    ..._zombies,
    ..._projectiles,
    ...walls,
  ];

  /// Lets [Collisions] tell things they were hit, then reports what happened.
  void _collide() {
    final healthBefore = player.health;
    _collisions.resolve(
      _hittables,
      onSound: (sound) => onEvent?.call(Impact(sound)),
    );

    _projectiles.removeWhere((projectile) => projectile.isSpent);
    final dead = _zombies.where((zombie) => !zombie.isActive).toList();
    for (final zombie in dead) {
      _zombies.remove(zombie);
      _corpses.add(zombie);
      onEvent?.call(ZombieKilled(zombie.type.points));
    }
    if (player.health < healthBefore) {
      onEvent?.call(PlayerHit(player.health));
      if (isOver) onEvent?.call(const PlayerDied());
    }
  }

  void _tickCorpses(double dt) {
    for (final corpse in _corpses) {
      corpse.tick(dt);
    }
    _corpses.removeWhere((corpse) => corpse.deathTimer <= 0);
  }

  void _moveZombies(double dt) {
    for (final zombie in _zombies) {
      zombie
        ..tick(dt)
        ..chase(player.x, player.z, dt);
    }
  }

  /// Puts [zombie] into the world.
  void addZombie(Zombie zombie) => _zombies.add(zombie);

  void _spawn(double dt) {
    final zombie = _spawner?.update(
      dt,
      playerX: player.x,
      playerZ: player.z,
      alive: _zombies.length,
    );
    if (zombie != null) addZombie(zombie);
  }

  void _advanceProjectiles(double dt) {
    for (final projectile in _projectiles) {
      projectile.advance(dt);
    }
    _projectiles.removeWhere((p) => p.isExpired || p.isOutside(arenaSize / 2));
  }

  void _fire(double dt, InputSnapshot input) {
    _cooldown = math.max(0, _cooldown - dt);
    if (!input.firing) return;

    final from = (x: player.x, z: player.z);
    final target = input.autoAim
        ? nearestTarget(
            from,
            _zombies.map((zombie) => (x: zombie.x, z: zombie.z)),
            range: autoAimRange,
          )
        : input.aim;
    if (target == null) return;

    final dx = target.x - from.x;
    final dz = target.z - from.z;
    final distance = math.sqrt(dx * dx + dz * dz);
    // Aiming at the player's own position has no direction.
    if (distance == 0) return;

    // The player faces the target even between shots.
    player.heading = math.atan2(dx, dz);
    if (_cooldown > 0) return;

    _projectiles.add(
      Projectile(
        x: from.x,
        z: from.z,
        velocityX: dx / distance * Projectile.speed,
        velocityZ: dz / distance * Projectile.speed,
      ),
    );
    _cooldown = fireCooldown;
    onEvent?.call(const ShotFired());
  }

  void _movePlayer(double dt, InputSnapshot input) {
    var dx = input.moveX;
    var dz = input.moveZ;
    final walkTo = input.walkTo;
    if (dx == 0 && dz == 0 && walkTo != null && dt > 0) {
      // Walk toward the tapped point, slowing on the last step so the player
      // stops on it instead of overshooting.
      final toX = walkTo.x - player.x;
      final toZ = walkTo.z - player.z;
      final distance = math.sqrt(toX * toX + toZ * toZ);
      if (distance > 0) {
        final fraction = math.min(1, distance / (Player.speed * dt));
        dx = toX / distance * fraction;
        dz = toZ / distance * fraction;
      }
    }
    // Two keys held at once give length ~1.41; limit it so diagonals are not
    // faster. A short vector (a half-pushed stick) is kept as is.
    final length = math.sqrt(dx * dx + dz * dz);
    if (length > 1) {
      dx /= length;
      dz /= length;
    }
    if (dx != 0 || dz != 0) player.heading = math.atan2(dx, dz);
    final fromX = player.x;
    final fromZ = player.z;
    player
      ..x = (player.x + dx * Player.speed * dt).clamp(-_limit, _limit)
      ..z = (player.z + dz * Player.speed * dt).clamp(-_limit, _limit)
      ..stepX = player.x - fromX
      ..stepZ = player.z - fromZ;
  }
}
