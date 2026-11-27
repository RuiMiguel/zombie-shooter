# Phase 5: shooting (milestone 4)

Goal: fire projectiles toward the mouse pointer (or, on touch, at the nearest zombie), and learn how a **screen pixel becomes a place in the 3D world**.

## 1. How flutter_scene works (the concepts this phase uses)

### From a pixel to the ground: unprojection

The mouse gives a 2D screen position. The game needs a position on the ground plane. Between them is a 3D problem.

1. **A camera turns the world into a picture.** Each frame the engine multiplies world positions by a *view-projection matrix* to get screen positions.
2. **A pixel is not a point, it is a ray.** Run that backwards and a single pixel corresponds to every point along a line leaving the camera. `camera.screenPointToRay(screenPosition, viewSize)` builds that line (a `Ray` with an `origin` and a `direction`). It needs `viewSize`, the logical size of the area the scene is drawn into, to know where the pixel sits between the screen edges. We get it from a `LayoutBuilder`, because `SceneView` does not expose its size.
3. **Find where the ray meets the ground.** The ground is the plane y = 0. A ray is `origin + t * direction`, so it reaches the ground when `origin.y + t * direction.y = 0`, i.e. `t = -origin.y / direction.y`. That is `groundHit(ray)` in plain Dart.
   - `direction.y` is about 0: the ray runs parallel to the ground and never arrives: **null**.
   - `t < 0`: the ground is behind the ray's start, so the ray points away: **null**.
   - Otherwise the hit is `(origin.x + t * direction.x, origin.z + t * direction.z)`.

`Ray` here is vector_math's pure-Dart `Ray`, so `groundHit` and everything that uses it stays GPU-free and testable.

### One node per bullet

The engine can add and remove nodes at any time: `scene.add(node)` and `scene.remove(node)`. Each bullet gets a node when it is fired and loses it when it disappears. Creating geometry and materials allocates GPU resources, so every bullet node shares **one** `Mesh` (one `SphereGeometry` and one `UnlitMaterial`). Only the node, a cheap transform, is created per shot.

## 2. What was created

### Simulation (pure Dart)

- **`GroundPoint`**: a record `({double x, double z})`, a point on the ground. The simulation is 2D: height is a rendering concern.
- **`groundHit(Ray)`**: described above.
- **`nearestTarget(from, targets, range:)`**: the closest target within the range, or null.
  - Ties go to the target that appears **first** in the list, so the result depends only on input order, never on hash order or float noise. The first candidate uses `<=` (so a target exactly at the range counts), and later ones must be strictly closer.
- **`Projectile`**: mutable `x`, `z`, constant velocity, an `age`. `speed = 20` units/s, `lifetime = 1.5` s, `radius = 0.15`. `isExpired` is the lifetime check, and `isOutside(limit)` is the arena check.
- **`InputSnapshot`** gained `firing`, `autoAim` and `aim` (a `GroundPoint?`).
- **`Simulation`** gained:
  - `projectiles`: a read-only view of the live bullets.
  - `fireCooldown = 0.25` s: the cooldown counts down by `dt`, and a shot is allowed when it reaches 0.
  - Firing: when `firing` is set, it aims at `input.aim`, or when `autoAim` is set, at `nearestTarget(...)` within `autoAimRange = 15`. No target means no shot, and aiming at the player's own position (zero length) also fires nothing, which avoids a divide by zero.
  - Each step moves bullets and removes those that expired or left the arena, then fires.
  - `autoAimTargets`: a callback that lists where auto-aim may shoot. It is empty until Phase 6 supplies zombies. It is a callback so it always reads current positions.

### Input

- **`PointerAim`** and **`PointerAimInput`**: a `Listener` that tracks only **mouse** events: position on hover and move, and `isFiring` while the primary button is held. A secondary button is ignored, and a cancel releases it.
- **Touch** needs no extra widget: while a finger is down (the stick is active) the game fires automatically at the nearest zombie. Whether input is "mouse" or "touch" is decided by the pointer kind of each event, so there is no mode state to get out of sync.

### View

- **`screenToGround(camera, point, viewSize)`** in `arena.dart`: `groundHit(camera.screenPointToRay(...))`. It lives in the view layer because it needs the engine's camera, while `groundHit` is in the simulation.
- **`GameView`** now also holds a `PointerAim`, the camera, and the measured view size. Each tick `_readInput` combines every device: keyboard plus stick for movement, and for shooting either the mouse (aimed through `screenToGround`) or the touch auto-aim.
- **`ProjectileNodes`** (in `entity_nodes.dart`): each frame, `sync(liveProjectiles)` adds a node for each new projectile, removes the node of each dropped one, and positions the rest. Creation, add and remove are passed in as functions, so it is tested with plain `Node()`s and no GPU.
- **`scene_factory.dart`**: creates the shared bullet mesh and wires `ProjectileNodes` to `scene.add` and `scene.remove`.

## 3. Why these choices

- **`groundHit` in the simulation, `screenPointToRay` in the view:** the math that needs the engine's camera stays out of the simulation, and the intersection stays testable.
- **A callback for auto-aim targets** rather than a zombie list: Phase 5 has no zombies yet, but the auto-aim rule is required now and is tested with fake targets.
- **Touch auto-fires while a finger is down:** the simplest rule that needs no extra button, and the plan says "no target: no fire".
- **Shared mesh, per-bullet node:** avoids creating GPU buffers on every shot.
- **Bullets removed on lifetime or leaving the arena:** at 20 units/s from the center the arena edge (15 units) is reached in 0.75 s, before the 1.5 s lifetime. So in practice the edge removes bullets, and the lifetime is the backstop if the arena or speed ever changes.

## 4. What was verified

- Analyzer clean. 108 tests pass. Coverage is 100% (with `scene_factory.dart` excluded).
- **Web (in-app browser):** holding the pointer to the right of the player fires bullets in a straight line to the right at steady spacing. I added a temporary debug print to read what the app saw: view size 1024x768, pointer (870.4, 384) gave ground (11.6, 0), which matches hand math (ndc x 0.7 times tan(22.5 degrees) times aspect times 30).
- **A harness quirk, not an app bug:** my first synthetic pointer events arrived at half the coordinates I sent (the preview pane scales synthetic coordinates by its pixel ratio of 2). The app received (435, 192) instead of (870, 384), and bullets flew up and left. I confirmed that from the debug print, then sent doubled coordinates and the bullets went right. The debug print was removed.

## 5. Not verified

- **macOS mouse play and the touch auto-aim on a device**: not run by hand. The mouse and touch paths are covered by widget tests.
- **Auto-aim against real zombies:** zombies arrive in Phase 6. Auto-aim is tested with fake targets.
- Bullet visuals are small yellow dots from 30 units up. They are visible, but tuning size and framing can wait for gameplay.
