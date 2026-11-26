---
title: "feat: flutter_scene top-down zombie shooter sample"
type: feat
date: 2026-11-26
---

## flutter_scene top-down zombie shooter sample - Extensive

## Overview

Build a top-down 3D zombie shooter in the existing `zombie_shooter` project (VGV `flutter_app`
template: bloc, l10n en/es, `very_good_analysis`) with `flutter_scene` 0.24.x and primitive geometry only.
The game grows through six milestones, each runnable on its own and each teaching one engine concept.
The audience is someone new to the engine who wants to understand every step. The package is pre-1.0
(0.25.0 is on `master` with breaking changes), so every API call is verified against the 0.24.6 tag.

Source brainstorm: `docs/brainstorm/2026-11-25-flutter-scene-zombie-shooter-brainstorm-doc.md`.

## Verified corrections to the brainstorm

- The per-frame hook is `SceneView.onTick(elapsed, dt)`, not `Scene.addTickListener` (which is for input snapshotting). `Component.update(dt)` drives per-node behavior such as the spinning cube.
- `windows/` and `web/` already exist; only `linux/` is missing.
- `dart run flutter_scene:init` is not needed for primitives; deferred to the optional `.glb` milestone.
- No ground-plane pick helper exists: unproject with `Camera.screenPointToRay`, then intersect `y = 0` (`t = -origin.y / dir.y`) in pure Dart.
- `kit.dart` ships `VirtualJoystick`, `NodePool`, `Steering` and others. This sample hand-rolls the stick for learning and creates and removes one node per projectile.
- `PhysicallyBasedMaterial.metallicFactor` defaults to 1.0; set 0 for non-metals. `node.position` and `localTransform` getters return copies; assign via setters or `mutateLocalTransform`.
- A camera looking straight down with `up = +Y` is degenerate; use `up: Vector3(0, 0, -1)`.

## Proposed Solution

Three layers with one direction of dependency: **simulation → events → cubit/UI**.

1. **Simulation** (`lib/game/simulation/`): plain Dart; imports no `package:flutter`, `package:flutter_scene` or `dart:ui`. It owns all rules and all gameplay state, including player HP and invulnerability. Entities are intentionally mutable (a 60 Hz loop; documented exception to VGV immutability). `Simulation.step(double dt, InputSnapshot input)` reports a sealed `SimulationEvent` (`ZombieKilled(points)`, `PlayerHit(remainingHealth)`, `PlayerDied`) to a callback. A pure-Dart `FrameClock` guards frame time (skip `dt <= 0`, clamp to 0.1 s, drop the first frame after a pause).
2. **Rendering** (`lib/game/view/`): `GamePage` provides `GameCubit`; `GameView` owns the `Simulation`, builds the `Scene`, creates one `Node` per entity, and in `SceneView.onTick` delegates to `FrameClock` and `Simulation.step`, then copies positions to nodes. `GameView` forwards simulation events to plain public cubit methods.
3. **UI state** (`lib/game/cubit/`): `GameCubit` holds `GameStatus {menu, playing, paused, gameOver}`, `score` and `health` (primitives only). It receives values from events and never imports the simulation or Flutter. Per-frame state never goes through bloc.

**Navigation.** `GameStatus` is the single source of truth: `App` shows the menu, game, pause overlay, or game-over view by status. There is no router.

### Decisions (redirect any you disagree with)

- Arena: bounded 30 × 30 plane; the player is clamped to it. Zombies spawn on a fixed ring at the arena edge at a fixed interval, at least 8 units from the player, capped at 50.
- Player 100 HP; zombie contact damage 10; 0.5 s player invulnerability after a hit; fire cooldown 0.25 s. Zombies chase the player directly and may overlap.
- Same-tick rules: a projectile hits at most one zombie (the nearest); kills resolve before damage; `PlayerDied` fires once, then stepping stops.
- Input: desktop and web use WASD/arrows plus the pointer (hold primary button to fire); touch shows a virtual stick and auto-aims at the nearest zombie in range (no target: no fire). Touch versus pointer is derived from the pointer event kind in one `Listener`; there is no mode state. Diagonals are normalized; held keys clear on focus loss.
- Pause: Esc/`P` and `AppLifecycleListener` (not resumed). Web tab hide is covered by Flutter's lifecycle on web.
- Restart goes straight to a fresh run; game-over also offers Menu. No persistence.
- No shadows (avoids the unverified orthographic-plus-shadows path); perspective top-down camera.
- GPU unavailable or init failure: `SceneView.errorBuilder` shows a localized message.

## Technical Approach

### Architecture

```
lib/
  app/                  App renders a view per GameStatus
  game/
    cubit/              GameCubit, GameState
    simulation/         simulation.dart (Simulation, SimulationEvent, collisions), player, zombie, projectile,
                        spawner, aiming.dart (aim, auto-aim, groundHit), frame_clock, input_snapshot
    input/              keyboard_input, virtual_stick
    view/               game_page, game_view, scene_factory (the only file that builds a real SceneView; coverage-excluded), arena, entity nodes, hud, menu, pause, game_over
  l10n/                 en, es
```

**Testing seam.** `SceneView` cannot render under `flutter test` (`Scene()` throws without a GPU context). `GameView` takes a plain constructor parameter for the scene-building widget; tests pass a fake. Everything in `simulation/` and `cubit/` is tested directly. Widget tests use `pumpApp` (updated to provide `GameCubit`) and `MockCubit<GameState>`; cubit tests use `blocTest`.

### Dependencies and platform

- `flutter_scene: ^0.24.6` (caret on 0.x already excludes 0.25.0; read the changelog before widening). `vector_math` as a direct dependency.
- Flutter GPU on every native platform (not web): macOS/iOS `Info.plist` `FLTEnableFlutterGPU` = `true`; Android `<application>` meta-data `io.flutter.embedding.android.EnableFlutterGPU` = `true`; Windows `windows/runner/main.cpp` `project.set_enable_flutter_gpu(true);`; Linux `linux/runner/my_application.cc` `fl_dart_project_set_enable_flutter_gpu(project, TRUE);`. Dev runs: `flutter run --enable-flutter-gpu`.
- Add `linux/**` to `analyzer.exclude` in `analysis_options.yaml`.
- Project SDK constraints already satisfy the package (`^3.10.0` / `>=3.47.0`); Windows and Linux release builds need Flutter 3.47.1+ (installed: 3.50.1). Confirm with `flutter pub get`.

## Implementation Phases

### Phase 1: Platform and dependency setup

- **Status:** Not started
- **Scope:** Add `linux/`, enable Flutter GPU on all native runners, add `flutter_scene` and `vector_math`, exclude `linux/**` from analysis, remove the counter feature, and keep the app compiling with a placeholder home.
- **Files touched:** `pubspec.yaml`, `analysis_options.yaml`, `linux/**`, `macos/Runner/Info.plist`, `ios/Runner/Info.plist`, `android/app/src/main/AndroidManifest.xml`, `windows/runner/main.cpp`, `lib/app/view/app.dart`, `test/app/view/app_test.dart`; delete `lib/counter/**`, `test/counter/**`.
- **Acceptance criteria:** `flutter pub get` resolves; web build compiles with the dependency (settles the shader build-hook risk early); counter and its tests are gone; analyzer clean.
- **Validation:** `flutter pub get && flutter analyze --fatal-infos && flutter test && flutter build web`

### Phase 2: Spinning cube (milestone 1)

- **Status:** Not started
- **Scope:** `GamePage` (provides `GameCubit` stub) and `GameView` showing a spinning `CuboidGeometry` with `UnlitMaterial` in a `SceneView` (`Scene`, `Node`, `Mesh`, camera, `Component.update`, `Scene.initializeStaticResources`). Scene-building widget injected as a constructor parameter; `scene_factory.dart` holds the real one. Localized GPU-unavailable fallback via `errorBuilder`. Update `pumpApp` and `app_test.dart`. Gate cube spin on `disableAnimations`.
- **Files touched:** `lib/game/view/{game_page,game_view,scene_factory,spinning_cube}.dart`, `lib/game/cubit/*.dart`, `lib/app/view/app.dart`, `lib/l10n/arb/app_{en,es}.arb`, `test/helpers/pump_app.dart`, `test/game/view/*_test.dart`
- **Acceptance criteria:** The cube spins on macOS and web; the fallback renders when the fake scene builder throws; l10n keys exist in en and es.
- **Validation:** `flutter analyze --fatal-infos && flutter test` and `manual 1. flutter run -d macos --enable-flutter-gpu and confirm a spinning cube 2. flutter run -d chrome and confirm the same`

### Phase 3: Lighting and materials (milestone 2)

- **Status:** Not started
- **Scope:** Ground `PlaneGeometry`; lit cuboid, sphere and capsule with `PhysicallyBasedMaterial` (`metallicFactor = 0`) beside an `UnlitMaterial` shape; `DirectionalLight` without shadows; top-down `PerspectiveCamera(up: Vector3(0, 0, -1))` built inline in `arena.dart`. Comments name each concept for the learner.
- **Files touched:** `lib/game/view/arena.dart`, `lib/game/view/game_view.dart`
- **Acceptance criteria:** Top-down view of a lit arena; lit and unlit shapes visibly differ; camera looks straight down with the intended screen orientation.
- **Validation:** `flutter analyze --fatal-infos && flutter test` and `manual 1. Run on macOS and web 2. Confirm lit and unlit shapes differ and the view is top-down`

### Phase 4: Player movement (milestone 3)

- **Status:** Not started
- **Scope:** Pure-Dart `Player`, `FrameClock`, `InputSnapshot` and `Simulation.step` with arena clamp and normalized diagonals; keyboard input (cleared on focus loss); hand-rolled `VirtualStick` (a `Listener`, shown for touch pointer kind); node sync in `SceneView.onTick` delegating to `FrameClock`.
- **Files touched:** `lib/game/simulation/{simulation,player,frame_clock,input_snapshot}.dart`, `lib/game/input/{keyboard_input,virtual_stick}.dart`, `lib/game/view/{game_view,entity_nodes}.dart`, `test/game/simulation/*_test.dart`, `test/game/input/*_test.dart`
- **Acceptance criteria:** Player moves with WASD and the stick, stops at arena edges, moves at equal speed diagonally; `FrameClock` skips `dt <= 0`, clamps to 0.1 s and drops the first frame after resume (unit tested); stuck keys clear on focus loss.
- **Validation:** `flutter analyze --fatal-infos && flutter test` and `manual 1. macOS: WASD moves the player 2. iOS or Android: the stick moves the player 3. Alt-Tab while holding W and confirm the player stops`

### Phase 5: Shooting (milestone 4)

- **Status:** Not started
- **Scope:** `Projectile` (speed, lifetime, arena bounds); fire cooldown; `aiming.dart` with pure-Dart `groundHit(ray)` plus `Camera.screenPointToRay` (view size from `LayoutBuilder`) and nearest-target auto-aim; one node added and removed per projectile.
- **Files touched:** `lib/game/simulation/{projectile,aiming,simulation}.dart`, `lib/game/view/{game_view,entity_nodes}.dart`, `test/game/simulation/{projectile,aiming}_test.dart`
- **Acceptance criteria:** Holding the primary button fires toward the pointer at the cooldown rate; projectiles expire by lifetime and at arena edge; `groundHit` returns null for rays parallel to or pointing away from the plane; auto-aim picks the nearest target with deterministic tie-breaking and fires nothing when none is in range.
- **Validation:** `flutter analyze --fatal-infos && flutter test` and `manual 1. macOS: aim with the mouse and hold click 2. Confirm shots follow the pointer at a steady rate`

### Phase 6: Zombies, spawning and collisions (milestone 5)

- **Status:** Not started
- **Scope:** `Zombie` chasing the player; fixed-interval `Spawner` (arena-edge ring, minimum 8 units from the player, cap 50, injectable seeded `Random`); circle collisions for projectile–zombie and zombie–player inside `simulation.dart`; same-tick ordering rules; `SimulationEvent`s.
- **Files touched:** `lib/game/simulation/{zombie,spawner,simulation}.dart`, `lib/game/view/entity_nodes.dart`, `test/game/simulation/{zombie,spawner,simulation}_test.dart`
- **Acceptance criteria:** Zombies never spawn within 8 units of the player or beyond the cap; a projectile kills at most one zombie; two zombies reaching the player in one tick yield one `PlayerHit` per invulnerability window; `PlayerDied` fires exactly once and stepping then stops.
- **Validation:** `flutter analyze --fatal-infos && flutter test` and `manual 1. macOS: play for 60 seconds 2. Confirm zombies chase, die when shot and damage the player on contact`

### Phase 7: Game loop and HUD (milestone 6a)

- **Status:** Not started
- **Scope:** `GameCubit` (`menu`, `playing`, `paused`, `gameOver`; `score`; `health`) fed by simulation events through public methods; `App` renders menu, game, or game-over by status; HUD with score and health; Restart (fresh `Simulation` and scene) and Menu actions; en and es strings with placeholders for score and health (`required-resource-attributes: true`, `untranslated-messages-file` in `l10n.yaml`).
- **Files touched:** `lib/game/cubit/*.dart`, `lib/game/view/{menu_view,hud,game_over_view,game_page,game_view}.dart`, `lib/app/view/app.dart`, `l10n.yaml`, `lib/l10n/arb/app_{en,es}.arb`, `test/game/cubit/*_test.dart`, `test/game/view/*_test.dart`
- **Acceptance criteria:** Menu → play → game over → restart works; the cubit emits only on score, health, or status change; game-over emits once; nothing emits after restart or `close` (tested with `blocTest`); every status renders under `MockCubit` in widget tests; no hardcoded user-facing strings.
- **Validation:** `flutter gen-l10n && flutter analyze --fatal-infos && flutter test` and `manual 1. Play to death on macOS and web 2. Restart and confirm score and health reset`

### Phase 8: Pause, accessibility and docs (milestone 6b)

- **Status:** Not started
- **Scope:** Pause on Esc/`P` and `AppLifecycleListener`; pause overlay; checklist of disposed resources on restart and close (lifecycle listener, `FocusNode`, key handlers, event subscription, scene nodes), each tested. Accessibility: `Semantics` for HUD and a game-over announcement; keyboard-navigable menu; 48 dp tap targets; a non-drag movement alternative for touch (tap a ground point to walk toward it); HUD contrast over the scene; works at text scale 2.0. README milestone guide.
- **Files touched:** `lib/game/cubit/*.dart`, `lib/game/view/{pause_view,hud,game_view,virtual_stick}.dart`, `lib/game/simulation/simulation.dart`, `lib/l10n/arb/app_{en,es}.arb`, `README.md`, `test/game/**`
- **Acceptance criteria:** Pausing stops stepping and resume produces no zombie burst (`FrameClock` test); widget tests pass `androidTapTargetGuideline` and `labeledTapTargetGuideline`; semantics assertions cover HUD and game-over; resources are released on restart and close; README explains each milestone and per-platform GPU setup.
- **Validation:** `flutter analyze --fatal-infos && flutter test` and `manual 1. Start a run, background the app or switch tabs, return and confirm it resumed paused 2. Enable VoiceOver and confirm HUD and game-over are announced 3. On touch, move by tapping the ground`

## Alternative Approaches Considered

- *Everything in bloc*: emits at 60 fps and fights the engine tick model.
- *No bloc*: drops the template's convention for coarse UI state.
- *`go_router` for menu and game-over*: duplicates `GameStatus`; rejected for a single source of truth.
- *Adopt `kit.dart` helpers now*: faster, but hides the fundamentals this sample teaches.

## Success Criteria

```success-criteria
GOAL: A tested, runnable top-down zombie shooter sample in zombie_shooter, built in six milestones with flutter_scene 0.24.x and primitive geometry, running on macOS and web and verified on one mobile target.

SUCCESS CRITERIA:
- flutter_scene is constrained to the 0.24 line | verify: grep -q "flutter_scene: \^0.24.6" pubspec.yaml
- Static analysis is clean | verify: flutter analyze --fatal-infos
- All tests pass | verify: flutter test
- Test coverage is complete, with only scene_factory.dart excluded | verify: very_good test --coverage --min-coverage 100
- Simulation code imports no Flutter, flutter_scene or dart:ui | verify: ! grep -rEl "package:flutter|package:flutter_scene|dart:ui" lib/game/simulation
- The template counter feature is removed | verify: test ! -d lib/counter && test ! -d test/counter
- Flutter GPU is enabled on every native runner | verify: grep -q FLTEnableFlutterGPU macos/Runner/Info.plist && grep -q FLTEnableFlutterGPU ios/Runner/Info.plist && grep -q EnableFlutterGPU android/app/src/main/AndroidManifest.xml && grep -q set_enable_flutter_gpu windows/runner/main.cpp && grep -q fl_dart_project_set_enable_flutter_gpu linux/runner/my_application.cc
- Web build compiles | verify: flutter build web
- Localization is complete for en and es | verify: flutter gen-l10n && test ! -s untranslated_messages.json
- Gameplay loop works on macOS | verify: manual 1. flutter run -d macos --enable-flutter-gpu 2. Start from the menu, move with WASD, aim and shoot with the mouse 3. Die and confirm the game-over screen shows the score 4. Restart and confirm a fresh run
- Gameplay works on web | verify: manual 1. flutter run -d chrome 2. Repeat the macOS loop
- Touch controls work on a mobile target | verify: manual 1. Run on an iOS simulator or Android device 2. Move with the stick and by tapping the ground 3. Confirm auto-aim fires at the nearest zombie
- Pausing on background works | verify: manual 1. Start a run 2. Background the app or switch tabs 3. Return and confirm the run is paused and resumes without a zombie burst
- Screen reader announces HUD and game-over | verify: manual 1. Enable VoiceOver or TalkBack 2. Play to death 3. Confirm score, health and the result are announced

NON-GOALS:
- .glb import and the importer build hook (flutter_scene:init)
- flutter_scene_input, flutter_scene_rapier, kit.dart helpers, audio
- First- and third-person cameras
- Persistent high score, shadows, ramping difficulty

VERIFICATION COMMAND: flutter analyze --fatal-infos && flutter test && ! grep -rEl "package:flutter|package:flutter_scene|dart:ui" lib/game/simulation && test ! -d lib/counter && flutter build web
```

## Dependencies & Prerequisites

- Flutter 3.50.1 stable, Dart 3.14.0 (installed).
- The target project is not a git repository. Run `git init` before `/build` so each phase can commit.
- `flutter pub get` pulls new transitive packages (`hooks`, `code_assets`, `data_assets`, `flutter_gpu_shaders`, `scene`, `flat_buffers`, `yaml_edit`).

## Risk Analysis & Mitigation

| Risk | Mitigation |
|---|---|
| Pre-1.0 API churn | Caret on 0.24; verify calls against the 0.24.6 tag |
| `SceneView` cannot render in `flutter test` | Constructor-injected scene widget; pure-Dart simulation and `FrameClock` |
| Shader build hook may break web | Phase 1 runs `flutter build web` |
| Mutating `position` or `localTransform` copies does nothing | Use setters or `mutateLocalTransform` |
| Windows and Linux GPU flag unproven on 3.50.1 | Smoke test if a machine is available; otherwise record as unverified |
| Viewport size for unprojection not exposed by `SceneView` | Use `LayoutBuilder` (confirm in Phase 5) |
| Mobile and web performance | Zombie cap of 50, no shadows; measure before tuning |

## Documentation Plan

`README.md` gets a milestone guide: what each milestone teaches, how to run with `--enable-flutter-gpu`, per-platform GPU setup, and the test strategy.

## References & Research

- Brainstorm: `docs/brainstorm/2026-11-25-flutter-scene-zombie-shooter-brainstorm-doc.md`
- Template files: `lib/bootstrap.dart`, `lib/app/view/app.dart`, `test/helpers/pump_app.dart`, `analysis_options.yaml`
- https://pub.dev/packages/flutter_scene, https://fscene.dev/getting-started/
- Source at tag: https://github.com/bdero/flutter_scene/tree/flutter_scene-0.24.6/packages/flutter_scene
- Unverified, to confirm in the named phase: how to obtain view size for unprojection (Phase 5); web build with the shader hook (Phase 1).
