import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/simulation/aiming.dart';

/// How high above the ground the camera hovers.
///
/// With a 45 degree vertical field of view, 30 units up shows about 25 units
/// of ground top to bottom, and more from side to side on a wide screen. On a
/// narrow screen the camera rises: see [fitArenaCamera].
const arenaCameraHeight = 30.0;

/// How far the camera leans from straight down, in radians. 0 is top-down; a
/// larger angle moves it back toward the bottom of the screen and shows more
/// of the sides of things.
const arenaCameraTilt = 0.4;

/// Where the camera sits when it is [height] units above the ground, leaning
/// [arenaCameraTilt] back (toward -Z) while it looks at the center.
Vector3 arenaCameraPosition(double height) =>
    Vector3(0, height, -height * math.tan(arenaCameraTilt));

/// The least ground width the camera always shows, in world units. A phone
/// held upright is narrow, and with a fixed field of view it would show only a
/// slice of the arena, so the camera rises until this much fits across.
const arenaMinVisibleWidth = 20.0;

/// How high the camera must be to show [arenaMinVisibleWidth] across a view
/// of [aspectRatio] (width / height), but never lower than
/// [arenaCameraHeight].
///
/// The camera's field of view is vertical, so the width it shows is
/// `2 * height * tan(fov / 2) * aspectRatio`. Solving for the height gives
/// the rise needed on a narrow screen; a wide screen keeps the default.
double arenaCameraHeightFor(double aspectRatio, {required double fovRadiansY}) {
  if (!aspectRatio.isFinite || aspectRatio <= 0) return arenaCameraHeight;
  final needed =
      arenaMinVisibleWidth / (2 * math.tan(fovRadiansY / 2) * aspectRatio);
  return math.max(arenaCameraHeight, needed);
}

/// Raises or lowers [camera] to suit a view of [viewSize]. Rendering and
/// aiming share the camera, so both see the change at once.
void fitArenaCamera(PerspectiveCamera camera, Size viewSize) {
  if (viewSize.isEmpty) return;
  camera.position = arenaCameraPosition(
    arenaCameraHeightFor(
      viewSize.width / viewSize.height,
      fovRadiansY: camera.fovRadiansY,
    ),
  );
}

/// The camera above the arena, leaning by [arenaCameraTilt].
///
/// A camera needs three things: where it is (`position`), what it looks at
/// (`target`), and which way is "up" on screen (`up`). The default `up` is +Y,
/// but a camera looking straight down the Y axis has +Y parallel to its view
/// direction, so "up on screen" is undefined and the view degenerates. We
/// choose `up = +Z` instead, which also works when the camera leans. Measured
/// on screen, flutter_scene then puts +Z at the top and +X on the right, so a
/// world position `(x, z)` maps naturally to screen right and up. (With
/// `up = -Z` the view is rotated 180 degrees and +X lands on the left.)
PerspectiveCamera buildArenaCamera() {
  return PerspectiveCamera(
    position: arenaCameraPosition(arenaCameraHeight),
    target: Vector3.zero(),
    up: Vector3(0, 0, 1),
  );
}

/// The sun: one [DirectionalLight].
///
/// A directional light has a direction but no position, like the sun: every
/// surface receives parallel rays. `direction` is the way the light travels,
/// here mostly downward and slightly toward +X and +Z, so the side of each
/// shape facing -X and -Z stays darker. The color is a warm white, and
/// [castsShadow] makes walls, zombies and the player throw shadows on the
/// ground. Only the first `shadowMaxDistance` units from the camera get
/// shadows, which covers the whole arena and keeps the shadow map sharp.
DirectionalLight buildArenaLight({bool castsShadow = true}) {
  return DirectionalLight(
    direction: Vector3(0.4, -1, 0.3),
    color: Vector3(1, 0.9, 0.75),
    intensity: 2.5,
    castsShadow: castsShadow,
    shadowMaxDistance: 70,
  );
}

/// A cool light that travels with the player: a [PointLight] shines in every
/// direction from one position and fades with distance. `range` is where its
/// light reaches zero, so nothing farther than that is lit by it.
PointLight buildPlayerLight() {
  return PointLight(color: Vector3(0.5, 0.7, 1), intensity: 12, range: 9);
}

/// The ground point under a screen position, or null if the view does not
/// reach the ground there.
///
/// This is how a mouse pointer becomes a place in the world:
///
/// 1. `camera.screenPointToRay` "unprojects" the pixel into a world ray that
///    leaves the camera through it. It needs the size of the view the scene is
///    drawn into, to know where the pixel sits between the screen edges.
/// 2. [groundHit] (pure Dart) intersects that ray with the ground plane.
GroundPoint? screenToGround(Camera camera, Offset point, Size viewSize) {
  return groundHit(camera.screenPointToRay(point, viewSize));
}
