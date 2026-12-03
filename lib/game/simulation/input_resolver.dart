import 'package:zombie_shooter/game/simulation/aiming.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';

/// Turns what every device reports this frame into one [InputSnapshot].
///
/// This holds the rules for combining devices, so they are testable without a
/// widget: movement from keys and stick adds up, a held mouse button fires at
/// the pointer, a touch auto-fires at the nearest zombie, and a tap-to-walk
/// target lasts until the player arrives or steers by hand.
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
    required bool stickActive,
    required bool mouseFiring,
    required GroundPoint? aim,
    required GroundPoint player,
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

    // A held mouse button fires at the pointer. A touch (the stick is down)
    // fires automatically at the nearest zombie. The pointer events decide
    // which one applies, so there is no "input mode" to track.
    return InputSnapshot(
      moveX: moveX,
      moveZ: moveZ,
      firing: mouseFiring || stickActive,
      autoAim: !mouseFiring && stickActive,
      aim: aim,
      walkTo: _walkTarget,
    );
  }
}
