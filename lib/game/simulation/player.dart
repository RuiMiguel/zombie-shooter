/// The player's state. Intentionally mutable: it is updated at 60 Hz by the
/// simulation, where allocating a new object per frame would be wasteful.
class Player {
  new({this.x = 0, this.z = 0});

  /// Movement speed in world units per second.
  static const speed = 8.0;

  /// Collision radius in world units.
  static const radius = 0.5;

  /// Health at the start of a run.
  static const maxHealth = 100;

  /// Remaining health; the player dies at 0.
  int health = maxHealth;

  /// Position on the ground plane. The simulation is 2D: Y (up) is a rendering
  /// concern.
  double x;
  double z;
}
