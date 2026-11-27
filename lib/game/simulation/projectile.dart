/// A bullet. Mutable for the same reason as `Player`: it updates every frame.
class Projectile {
  new({
    required this.x,
    required this.z,
    required this.velocityX,
    required this.velocityZ,
  });

  /// Speed in world units per second.
  static const speed = 20.0;

  /// Seconds before a projectile disappears on its own.
  static const lifetime = 1.5;

  /// Collision radius in world units.
  static const radius = 0.15;

  double x;
  double z;
  final double velocityX;
  final double velocityZ;

  /// Seconds since it was fired.
  double age = 0;

  void advance(double dt) {
    x += velocityX * dt;
    z += velocityZ * dt;
    age += dt;
  }

  /// Whether it has lived out its [lifetime].
  bool get isExpired => age >= lifetime;

  /// Whether it has left the square arena of half-width [limit].
  bool isOutside(double limit) => x.abs() > limit || z.abs() > limit;
}
