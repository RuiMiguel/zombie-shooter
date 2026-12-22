import 'package:zombie_shooter/game/simulation/aiming.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';

/// Turns what every device reports this frame into one [InputSnapshot].
///
/// This holds the rules for combining devices, so they are testable without a
/// widget: movement from keys and stick adds up, a held mouse button fires at
/// the pointer, the shoot button fires the way it is dragged, and a
/// tap-to-walk target lasts until the player arrives or steers by hand.
class InputResolver {
  GroundPoint? _walkTarget;

  /// Squared distance under which the player counts as arrived.
  static const _arrivedSquared = 1e-6;

  /// Sets where a touch tap asked the player to walk (null clears it).
  // ignore: use_setters_to_change_properties
  void walkTo(GroundPoint? target) => _walkTarget = target;

  InputSnapshot resolve({
    required double keyboardX,
    required double keyboardZ,
    required double stickX,
    required double stickZ,
    required bool mouseFiring,
    required GroundPoint? aim,
    required GroundPoint player,
    bool shootButton = false,
    ({double x, double z})? shootDirection,
  }) {
    // Keyboard and stick both contribute. The simulation limits the total.
    final moveX = keyboardX + stickX;
    final moveZ = keyboardZ + stickZ;
    // Steering by hand cancels a tap-to-walk.
    if (moveX != 0 || moveZ != 0) _walkTarget = null;

    final target = _walkTarget;
    if (target != null) {
      final dx = target.x - player.x;
      final dz = target.z - player.z;
      // Arrived (the simulation stops exactly on the target, give or take
      // floating point error).
      if (dx * dx + dz * dz < _arrivedSquared) _walkTarget = null;
    }

    // The mouse aims at a point. The shoot button gives a direction, turned
    // into a point ahead of the player. The pointer events decide which one
    // applies, so there is no "input mode" to track.
    final dragged = shootButton ? shootDirection : null;
    return InputSnapshot(
      moveX: moveX,
      moveZ: moveZ,
      firing: mouseFiring || shootButton,
      aim: mouseFiring
          ? aim
          : dragged == null
          ? null
          : (x: player.x + dragged.x, z: player.z + dragged.z),
      walkTo: _walkTarget,
    );
  }
}
