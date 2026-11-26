# Phase 4: player movement (milestone 3)

Goal: a player capsule you can move with the keyboard or a touch stick. This is the phase where the game stops being a scene and becomes a **simulation drawn by a scene**.

## 1. The big idea: simulation, then scene

```
input devices ──> InputSnapshot ──> Simulation.step(dt) ──> player.x / player.z
                                                              │
                              SceneView.onTick ── copies ───> Node.position
```

Three layers, one direction of dependency:

1. **Simulation** (`lib/game/simulation/`): plain Dart. It knows the rules (speed, arena size) and the state (player position). It imports no Flutter, no flutter_scene and no `dart:ui`. Because of that, every rule is unit-tested without a GPU. It is the reason this project can reach full test coverage on a 3D game.
2. **Input** (`lib/game/input/`): turns devices (keyboard, touch) into numbers.
3. **View** (`lib/game/view/`): owns the simulation, asks the engine to draw, and copies simulation positions onto scene nodes.

**Why not put the player position in the scene `Node` itself?** A `Node` can only be created with a GPU, so rules living on nodes would be untestable. The scene is just a picture of the state.

**Why not put the position in a bloc?** It changes 60 times a second. Bloc is for coarse UI state (menu, score, game over), not per-frame data.

### How flutter_scene runs a frame

`SceneView` owns a ticker. Every display frame it calls `onTick(elapsed, deltaSeconds)` and then renders. `deltaSeconds` is measured wall time between ticks. `onTick` is where per-frame game logic goes. (Phase 2 used a `Component.update`, which suits behavior that belongs to one node. `onTick` suits whole-game logic.)

A node's transform is changed through setters: `node.position = Vector3(...)`. The `position` getter returns a copy, so `node.position.x = 1` silently does nothing.

## 2. What was created

### Simulation (pure Dart)

- **`InputSnapshot`**: `moveX`, `moveZ`. All devices reduce to this. `+X` is screen right and `+Z` is screen up (see Phase 3). It has a `const idle`.
- **`Player`**: mutable `x`, `z`, plus `speed = 8` units/s and `radius = 0.5`. Mutable on purpose: a 60 Hz loop should not allocate a new object per frame. This is a documented exception to VGV's immutability convention, confined to the simulation.
- **`Simulation`**: `step(dt, input)`.
  - **Diagonal normalization:** two keys give a vector of length about 1.41, which would be 41% faster. If the length exceeds 1 it is scaled down to 1. A shorter vector (a half-pushed stick) is kept, so analog speed works.
  - **Arena clamp:** the player's center stays within `arenaSize / 2 - radius`, so the body never leaves the arena.
  - `arenaSize = 30` now lives here, because the view layer cannot be imported by the simulation.
- **`FrameClock`**: `advance(rawDelta)` returns the safe step.
  - `rawDelta <= 0` returns 0 (skip).
  - Long frames are clamped to 0.1 s, so a hiccup cannot teleport the player through a wall (or, later, a zombie burst).
  - `markResumed()` makes the next frame return 0, because that frame's delta spans the whole pause.

### Input

- **`KeyboardMovement`**: tracks held keys (WASD and arrows) and exposes `x` and `z`. Opposite keys cancel.
- **`KeyboardInput`** (widget): a `Focus` that feeds key events in.
  - **Stuck-key protection:** if you hold W and Alt-Tab away, the key-up never arrives. So held keys are cleared when focus is lost (`onFocusChange`) and when the app lifecycle goes `inactive` (`AppLifecycleListener`, disposed with the widget).
- **`StickMovement`** (pure math): a floating joystick. `begin` records where the finger landed, `update` measures the drag (limited to a 56 px radius), and `x`/`z` are the drag divided by that radius (so 0 to 1). Screen Y grows downward, so `z = -dy / radius`.
- **`VirtualStick`** (widget): a `Listener` that reacts only to **touch** pointers. It draws a base circle and a knob while active. It follows the first touch only and ends on up or cancel. A mouse never shows the stick, so there is no "touch mode" state: the pointer kind of each event decides.

### View

- **`GameView`** is now a `StatefulWidget` that owns the `Simulation`, `FrameClock`, `KeyboardMovement` and `StickMovement`. Each tick it asks the clock for a step and calls `simulation.step` with the keyboard and stick added together (the simulation caps the total).
- **`SceneBindings`** replaces the old error callback in the scene-builder seam. It carries `simulation` (to draw), `onTick` (to advance) and `onError` (the GPU fallback). Tests grab the bindings and call `onTick(0.1)` directly, so ticking is tested without a GPU.
- **`entity_nodes.dart`**: `syncPlayerNode(node, player)` copies x and z and stands the capsule on the ground (y is half its height). It needs no GPU (a `Node` with no mesh is fine), so it is unit tested.
- **`scene_factory.dart`**: now builds the ground and a lit blue capsule for the player, and its `SceneView.onTick` runs "advance simulation, then sync the node".
- **Removed:** the demo spinning cube and shapes from Phases 2-3 (`SpinningCube` and its test). They were milestone demonstrations. They remain in git history (commits `2be840c`, `e407172`), and leaving unused code in the final game would be dead code.

### Name clash

Flutter's physics library also exports a class called `Simulation`. In files that import both, `material_ui` is imported with `hide Simulation`. Renaming ours would work too, but the plan and its docs use `Simulation`.

## 3. Why these choices

- **Clamping the step instead of looping fixed sub-steps:** simplest thing that prevents tunneling at this speed and scale.
- **Normalize only when the length exceeds 1:** keeps analog stick speed while still fixing the diagonal bug.
- **Clear keys on focus loss and lifecycle `inactive`:** browsers and desktops do not reliably deliver key-ups when the window loses focus.
- **Hand-rolled stick instead of flutter_scene's `kit.dart` `VirtualJoystick`:** the plan is a learning sample, and the kit hides the fundamentals.
- **Pointer kind decides touch versus mouse:** no mode flag to get out of sync.

## 4. What was verified

- Analyzer clean. 58 tests pass. Coverage is 100% (with `scene_factory.dart` excluded by its `coverage:ignore-file`).
- **Web (in-app browser):** the capsule renders at the arena center, holding D moves it right, and holding W moves it up the screen. The browser pane only produced about 1 frame per second, so each frame was clamped to 0.1 s. The capsule moved by the clamped amount (about 2.4 units in 3 s), which also shows `FrameClock` clamping working in practice.
- Edge clamping, diagonal speed and stick math are covered by unit tests, not by eye.

## 5. Not verified

- **macOS keyboard run** and **Alt-Tab while holding W**: not run by hand. The focus-loss and lifecycle logic is covered by widget tests.
- **Touch stick on iOS or Android:** not run on a device or simulator. It is covered by widget tests using touch pointers.
