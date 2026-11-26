/// What the player is asking for this frame, independent of the device.
///
/// Keyboard, touch stick and (later) pointer input are all reduced to this one
/// value, so the simulation never knows which device produced it.
///
/// [moveX] and [moveZ] are world-axis intents: +X is screen right and +Z is
/// screen up. They may exceed length 1 (two keys held at once); the simulation
/// limits the combined length to 1.
class InputSnapshot {
  const new({this.moveX = 0, this.moveZ = 0});

  static const idle = InputSnapshot();

  final double moveX;
  final double moveZ;
}
