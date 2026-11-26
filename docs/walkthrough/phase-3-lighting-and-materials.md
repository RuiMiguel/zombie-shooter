# Phase 3: lighting and materials (milestone 2)

Goal: turn the lone cube into a top-down arena, and learn **materials**, **lights** and the **camera**.

## 1. How flutter_scene works (the concepts this phase uses)

### Unlit versus lit

A material decides how a surface becomes pixels.

- **`UnlitMaterial`** outputs a flat color (`baseColorFactor`, optionally a texture and per-vertex colors). It ignores lights, so a sphere is a flat disc. Good for UI-like things, sprites and debug shapes.
- **`PhysicallyBasedMaterial`** (PBR) models how light interacts with a surface using a few intuitive parameters:
  - `baseColorFactor`: the surface color (a `Vector4` of r, g, b, a).
  - `metallicFactor`: 0 = dielectric (plastic, wood, skin), 1 = metal. **It defaults to 1.0**, and a metal reflects its surroundings, so it looks nearly black without something to reflect. For ordinary opaque objects, set it to 0.
  - `roughnessFactor`: 0 = glossy mirror-like highlights, 1 = fully matte.
  - PBR shading depends on the surface *normal* (the direction the surface faces) relative to the light. That is why a lit sphere is bright where it faces the light and dark on the far side.

### Lights

- **`DirectionalLight`** is the sun. It has a **direction** (the way the light travels) and `intensity`, but no position: every point receives parallel rays.
- A scene can hold one directly: `scene.directionalLight = light`. (You can also attach a `DirectionalLightComponent` to a node and aim the node.)
- The scene also has a built-in default "studio" environment that supplies soft ambient light, so unlit-by-your-light shapes are not pitch black.
- **Shadows** are off (`castsShadow` defaults to false). They add GPU cost and a code path we have not verified with this camera. The plan leaves them out.

### Primitive geometry

- `PlaneGeometry(width:, depth:)` lies flat in the XZ plane (the ground). `y` is up.
- `SphereGeometry(radius:)`, `CuboidGeometry(extents)`.
- `CapsuleGeometry(radius:, height:)`: `height` is only the straight middle section, so total height is `height + 2 * radius`.

### The camera

`PerspectiveCamera(position:, target:, up:)` is a view setup, not a node. It looks from `position` toward `target`, with `up` deciding which way is up on screen.

- **Why `up` must change for top-down:** the default `up` is +Y. A camera looking straight down the Y axis has its view direction parallel to +Y, so "up on screen" is undefined (a degenerate view). We pick a different `up`.
- **What the plan said and what the engine did:** the plan proposed `up = -Z`. I rendered it and found that flutter_scene then puts **+X on the left**, so keyboard "right" would move things leftward on screen. Rotating by 180 degrees (`up = +Z`) gives **+X on the right and +Z at the top**, and I confirmed that by staggering one shape in Z. So world `(x, z)` maps to screen (right, up) naturally. This is an intentional, measured deviation from the plan's value.
- **Field of view and height:** with a 45 degree vertical FOV and the camera at height 30, about 25 ground units are visible top to bottom (more side to side on wide screens).

## 2. What was created

### `lib/game/view/arena.dart` (pure Dart plus camera and light data)

- `arenaSize = 30`, `arenaCameraHeight = 30`.
- `buildArenaCamera()` returns the top-down `PerspectiveCamera` described above.
- `buildArenaLight()` returns a `DirectionalLight` pointing mostly down, slightly toward +X and +Z, with `intensity: 3`.
- **Why this file can be tested:** creating a camera or light needs no GPU, but creating *geometry* and *materials* does (a `CuboidGeometry` throws under `flutter test`: "Flutter GPU requires the Impeller rendering backend"). So `arena.dart` holds only GPU-free values, and all GPU objects are built in `scene_factory.dart`. The plan listed shape building in `arena.dart`; I moved it to `scene_factory.dart` to keep `arena.dart` unit-testable and coverage honest.

### `lib/game/view/scene_factory.dart` (changed)

- Builds the scene: ground plane (dark green-grey PBR), lit red cuboid (still spinning via `SpinningCube`, so you can watch its faces brighten and darken as they turn through the light), lit blue sphere, lit yellow capsule, and an **unlit blue sphere**.
- The lit blue sphere and unlit blue sphere have the same `baseColorFactor`, so the only difference you see is lighting.
- Helpers: `_lit(color)` (PBR with `metallicFactor = 0`, `roughnessFactor = 0.6`), `_shape(geometry, material, position)`, `_ground()`.
- Node positions are assigned with the `position` setter: the getter returns a copy, so `node.position.y = 1` would silently do nothing.
- The capsule sits at z = +4 so the screenshot shows which way is up.
- I used `Node()..position = ...` instead of `Matrix4.translation`, because `package:flutter/widgets.dart` exports the 64-bit `Matrix4` from `vector_math_64`, which clashes with flutter_scene's `vector_math`.

### Tests (`test/game/view/arena_test.dart`)

- Camera hovers above the origin and looks at it.
- `up` is not parallel to the view direction (cross product has length 1), so the view is never degenerate.
- The camera shows most of the arena top to bottom (`2 * height * tan(fov / 2)` exceeds 75% of the arena size).
- Light travels mostly downward, and does not cast shadows.

## 3. Why these choices

- **PBR, `metallicFactor = 0`:** matches the plan, and avoids the near-black default for a non-metal.
- **One directional light, no shadows:** the simplest setup that shows shape. Shadows would need cascade and bias tuning.
- **Same color lit and unlit sphere:** a controlled comparison, so you learn what lighting adds.
- **Perspective top-down camera:** the plan rejected orthographic-plus-shadows as unverified. Perspective also makes tall shapes show a little side detail.
- **Camera orientation measured, not assumed:** pre-1.0 engine conventions can surprise you. A 3-second screenshot beats a wrong assumption that would mirror all later input.

## 4. What was verified

- Analyzer clean, 15 tests pass.
- **Web** (in-app browser): the top-down arena renders. Lit shapes shade across their surfaces, the unlit sphere is flat, and the staggered capsule appears at the top, confirming +Z up and +X right.
- **macOS:** the debug build compiles and launches, runs with no exceptions in the log, and flutter_scene reports building render pipelines, so it is drawing. I did not capture a macOS screenshot.

## 5. Things to know

- The Flutter tool again rewrote `.gitignore` and macOS Xcode files during the macOS build, and DevTools created `devtools_options.yaml`. All were reverted or removed before the commit.
- The shapes look small because the camera is 30 units up. Later phases tune size and framing when gameplay needs it.
