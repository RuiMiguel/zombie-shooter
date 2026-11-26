# Phase 2: spinning cube (milestone 1)

Goal: put the smallest possible 3D scene on screen, and learn the four core flutter_scene ideas: **Scene**, **Node**, **Mesh** (= Geometry + Material), and **Component**.

## 1. How flutter_scene works (the concepts this phase uses)

```
SceneView (widget)  ──renders──>  Scene
                                   └─ root Node
                                       └─ Node (our cube)
                                           ├─ MeshComponent ── Mesh ── CuboidGeometry + UnlitMaterial
                                           └─ SpinningCube (our Component)
```

- **`Scene`** is the world. It owns the root of the **scene graph** and the renderer. You add `Node`s to it with `scene.add(node)`. A scene holds GPU resources, so it has a `dispose()`.
- **`Node`** is a transform (position, rotation, scale) in the graph, relative to its parent. A node on its own is invisible. It is a "place", not a "thing". It becomes visible when it carries a mesh, and it gets behavior when it carries components.
- **`Mesh`** pairs a **`Geometry`** (the vertices: shape) with a **`Material`** (the shader and its parameters: look). `Node(mesh: ...)` is shorthand for adding a `MeshComponent`.
- **`CuboidGeometry(extents)`** is a built-in box. Primitives (cube, sphere, capsule, plane...) need no asset files, so the project needs no model importer.
- **`UnlitMaterial`** draws a flat color or texture with no lighting. Lighting arrives in Phase 3 with `PhysicallyBasedMaterial`.
- **`Component`** is behavior attached to a node. The engine calls `update(deltaSeconds)` once per frame for every attached, mounted, enabled component. This is the engine's built-in per-node tick.
- **`SceneView`** is the widget that displays a scene. It owns the frame ticker and calls `Scene.render` each frame, so we never write a `CustomPainter`.
- **`Scene.initializeStaticResources()`**: the engine loads its shader bundle asynchronously. Geometry and materials touch that bundle, so they must be created after it finishes. Constructing a `Scene` also starts this load in the background.
- **Camera**: `PerspectiveCamera(position:, target:, up:)`. Defaults are target at the origin and up = +Y. We use `position: (2, 2, -4)` to look at the cube from above and to the side.

## 2. What was created

### State (`lib/game/cubit/`)

- **`GameState`**: an `Equatable` class with one field, `GameStatus status`. `GameStatus` is an enum `{menu, playing, paused, gameOver}` that will drive which screen shows.
- **`GameCubit`**: starts at `GameState()`. It is a stub: later phases add score, health and transitions.
- **Why a cubit now:** the plan makes `GamePage` provide it, and later phases need it. Only coarse UI state ever goes here. **Per-frame data never goes through bloc**: it changes 60 times a second and belongs to the engine's own tick.
- **Why `equatable`:** VGV convention for state value equality, so a cubit does not emit twice for equal states. It was added to `pubspec.yaml`.

### Views (`lib/game/view/`)

- **`GamePage`**: provides `GameCubit` via `BlocProvider`, then shows `GameView`. This is the VGV Page/View split: the page wires dependencies, the view renders.
- **`GameView`**: a `Scaffold` that hosts whatever the injected `sceneBuilder` returns.
- **`SceneWidgetBuilder`** (typedef): `Widget Function(BuildContext, GpuErrorBuilder onError)`. This is the **testing seam**.
  - **Why:** `Scene()` needs a GPU context and throws under `flutter test`. If `GameView` created the `SceneView` itself, nothing in it could be widget-tested.
  - **How it works:** the app passes the real builder, and tests pass a fake `Text('fake scene')`. A fake can also call `onError(...)` to prove the fallback screen.
- **`GpuUnavailableView`**: a localized message shown when the engine cannot start (no GPU, or Flutter GPU not enabled).
- **`SpinningCube`** (a `Component`): each `update(dt)` adds `radiansPerSecond * dt` to an angle and assigns `node.rotation = Quaternion.axisAngle(Y, angle)`.
  - **Why multiply by `dt`:** the speed is then in real seconds, so it looks the same on 60 Hz and 120 Hz screens.
  - **Why assign through the setter:** `node.rotation` returns a **copy**. Mutating it does nothing. Assign a new value instead.
  - **Why it is testable:** it is plain Dart on a `Node` with no mesh, so no GPU is needed.
- **`scene_factory.dart`**: the **only** file that builds a real `SceneView`, marked `// coverage:ignore-file`.
  - `_SpinningCubeScene` creates the `Scene`, awaits `Scene.initializeStaticResources()`, then builds the cube node and adds the `SpinningCube` component. Failures call `onError`.
  - The `SceneView` also gets an `errorBuilder`, which covers failures after startup (for example a web shader-bundle fetch failure).
  - `CuboidGeometry(..., debugColors: true)` gives each corner its own color. An unlit, single-color cube would render as a flat silhouette, and per-vertex colors make the 3D shape visible while it spins.
  - **Reduced motion:** `_spin.enabled = !MediaQuery.disableAnimationsOf(context)`. `Component.enabled == false` skips `update`, so the cube freezes when the OS asks to reduce motion. This reuses an engine feature, so no custom flag is needed.

### App wiring

- **`App`** takes `sceneBuilder`, defaulting to the real `buildGameScene`. `main_*.dart` still calls `const App()`, so production code needs no change, and tests inject a fake.
- **l10n**: `gpuUnavailableMessage` added to `app_en.arb` and `app_es.arb`.

### Tests

- `game_cubit_test.dart`: initial state is the menu; `GameState` value equality.
- `spinning_cube_test.dart`: rotates by speed × delta; accumulates across updates; custom speed; unrotated before the first update. Expected values come from vector_math's own `Quaternion.axisAngle(...).rotated(...)`, so the tests prove the node turns by the right angle without hardcoding a sign convention. (My first version hardcoded the wrong sign and failed. The code was fine, the expectation was wrong.)
- `game_view_test.dart`: renders the injected scene; renders the localized fallback when the scene reports an error.
- `game_page_test.dart`: `GamePage` provides a `GameCubit` that starts on the menu.
- `app_test.dart`: `App` renders `GamePage` with the injected scene.
- `test/helpers/pump_app.dart`: now wraps widgets in a `GameCubit` provider, with an optional `gameCubit` parameter so later tests can pass a `MockCubit`.

## 3. Why these choices

- **Injected scene builder instead of mocking flutter_scene:** a thin seam is simpler than faking a graphics engine.
- **A `Component` for the spin instead of rotating inside `SceneView.onTick`:** a component lives with its node and the engine drives it, so you learn the per-node behavior model. `SceneView.onTick` is the right hook for whole-game logic, and we use it from Phase 4.
- **`UnlitMaterial` now, PBR later:** it isolates "geometry and node transforms" from "lighting". Phase 3 changes only the material and adds a light.
- **Scene created in `initState` and awaited, instead of in a field initializer:** geometry construction depends on the shader bundle being loaded, and creation can fail, which we turn into the localized fallback.

## 4. What was verified

- Analyzer clean. 10 tests pass.
- **Web:** ran `flutter run -d web-server -t lib/main_development.dart` and opened it in the in-app browser. The cube renders with per-corner colors, and two screenshots a few seconds apart show different orientations, so it is spinning.
- **macOS:** `flutter build macos --debug --flavor development` succeeds, and the app launches and runs. The log shows flutter_scene building render pipelines for `UnlitMaterial` on `CuboidGeometry`, so it is drawing. I did not capture a macOS screenshot, so the visible spin there is unconfirmed by eye.

## 5. Things to know

- The log line "pipeline build took Nms mid-frame" is flutter_scene saying the first frame paid a one-time shader-compile cost. It suggests drawing each material once during a loading screen. Not needed for this sample.
- The Flutter tool rewrote `.gitignore` and two macOS Xcode files during the macOS build. Those changes were reverted so they are not in the diff.
- `pub get` generated `linux/flutter/generated_plugin_registrant.*` and `generated_plugins.cmake`. They belong in the repo, and they are committed with this phase.
