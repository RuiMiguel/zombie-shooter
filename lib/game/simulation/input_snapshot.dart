import 'package:zombie_shooter/game/simulation/aiming.dart';

/// What the player is asking for this frame, independent of the device.
///
/// Keyboard, touch stick and pointer input are all reduced to this one value,
/// so the simulation never knows which device produced it.
///
/// [moveX] and [moveZ] are world-axis intents: +X is screen right and +Z is
/// screen up. They may exceed length 1 (two keys held at once); the simulation
/// limits the combined length to 1.
///
/// [firing] asks for shots. They go toward [aim] (a mouse target on the
/// ground), or at the nearest zombie when [autoAim] is true (touch).
///
/// [walkTo] is a ground point to walk toward (a touch tap). Any stick or key
/// movement overrides it.
class InputSnapshot {
  const new({
    this.moveX = 0,
    this.moveZ = 0,
    this.firing = false,
    this.autoAim = false,
    this.aim,
    this.walkTo,
  });

  static const idle = InputSnapshot();

  final double moveX;
  final double moveZ;
  final bool firing;
  final bool autoAim;
  final GroundPoint? aim;
  final GroundPoint? walkTo;
}
