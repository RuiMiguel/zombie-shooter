import 'package:vector_math/vector_math.dart';

/// A point on the ground plane. The simulation is 2D: `x` is right, `z` is up
/// the screen, and the height (Y) is ignored.
typedef GroundPoint = ({double x, double z});

/// Where [ray] meets the ground plane (y = 0), or null when it never does.
///
/// A ray is `origin + t * direction` for `t >= 0`. The ground is reached when
/// the height is zero: `origin.y + t * direction.y = 0`, so
/// `t = -origin.y / direction.y`.
GroundPoint? groundHit(Ray ray) {
  final dy = ray.direction.y;
  // Parallel to the ground: it never arrives (or lies in it).
  if (dy.abs() < 1e-9) return null;
  final t = -ray.origin.y / dy;
  // Negative t means the ground is behind the ray's start, so a ray that
  // points away from the ground misses it.
  if (t < 0) return null;
  return (
    x: ray.origin.x + t * ray.direction.x,
    z: ray.origin.z + t * ray.direction.z,
  );
}
