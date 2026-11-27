import 'dart:math' as math;

/// An enemy that walks straight at the player. Mutable for the same reason as
/// `Player`: it updates every frame.
class Zombie {
  new({required this.x, required this.z});

  /// Movement speed in world units per second (slower than the player).
  static const speed = 3.0;

  /// Collision radius in world units.
  static const radius = 0.5;

  /// Score awarded for killing it.
  static const points = 10;

  double x;
  double z;

  /// Moves up to `speed * dt` toward ([targetX], [targetZ]) and stops there
  /// instead of overshooting or dividing by zero.
  void chase(double targetX, double targetZ, double dt) {
    final dx = targetX - x;
    final dz = targetZ - z;
    final distance = math.sqrt(dx * dx + dz * dz);
    if (distance == 0) return;
    final step = math.min(speed * dt, distance);
    x += dx / distance * step;
    z += dz / distance * step;
  }
}
