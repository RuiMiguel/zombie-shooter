---
date: 2026-11-25
topic: flutter-scene-zombie-shooter
---

# Flutter Scene Zombie Shooter

## What We're Building

A top-down 3D zombie shooter sample game built with `flutter_scene`, aimed at someone new to the 3D engine who wants to understand each step. Version 1 uses only primitive geometry (cuboids, spheres, capsules, planes) with no `.glb` models. Importing `.glb` models is a later, optional milestone. Targets: desktop (macOS, Windows, Linux), mobile (iOS, Android) and web.

The game is built as **incremental milestones**, each runnable on its own and each introducing one concept:

1. Spinning cube + camera (Scene, Node, Mesh, SceneView, `Scene.initializeStaticResources()`)
2. Lighting and materials (PhysicallyBasedMaterial vs UnlitMaterial)
3. Player movement (keyboard / pointer / on-screen virtual stick)
4. Shooting (projectiles, aiming at the pointer)
5. Zombies, spawning and collisions
6. Game loop and HUD (menu, score, health, game over)

Later and out of scope for v1: `.glb` import (importer build hook), swapping in `flutter_scene_input` / `flutter_scene_rapier`, and researching first- or third-person cameras.

The target project already exists at `/Users/ruialonso/dev/flutter/personal/zombie_shooter` (VGV flutter_app template: bloc, l10n, very_good_analysis; Flutter 3.50.1 stable, Dart 3.14.0; not a git repo yet). It still contains the template's counter feature.

## Why This Approach

**Engine-owned simulation + GameCubit.** A plain-Dart game loop, driven by `Scene.addTickListener`, owns entities and per-frame updates. A `GameCubit` holds only coarse state: menu / playing / game over, score, health. Per-frame state never goes through bloc, so there are no 60 fps emits. Simulation logic stays pure Dart and is easy to unit test, and the project keeps its bloc convention. The cost is two sources of state to keep in sync.

Rejected alternatives:
- *Everything in bloc*: emits every frame and fights the engine's own tick model.
- *No bloc*: simplest, but drops the template's pattern.

**Top-down camera first.** It has the simplest input on all three target families (WASD plus pointer aim on desktop and web, virtual stick on touch) while still exercising cameras, nodes, lighting and picking. First- and third-person are deferred and need separate research (pointer lock on web and mobile, camera boom and follow-camera helpers in `package:flutter_scene/kit.dart`).

**Hand-rolled input and collisions first, packages later.** Keyboard/pointer via Flutter widgets and distance-based circle collisions teach the fundamentals and avoid native binaries. A later milestone can compare `flutter_scene_input` and `flutter_scene_rapier`.

## Key Decisions

- **Package**: `flutter_scene` ^0.24.6 (latest per pub.dev at brainstorm time; pre-1.0, so minor releases can have breaking changes. Pin and read the changelog on upgrade).
- **Flutter version**: 3.50.1 stable meets the stated minimum ("Flutter 3.47 (stable) or newer"); no master channel needed. Some features (Texture2DArray on Metal/Vulkan) want 3.50+, which we have. Dart SDK constraint in `pubspec.yaml` is `^3.13.0` and Flutter `^3.47.0`; the plan should confirm these against the package's own constraints with `flutter pub get`.
- **Impeller**: default renderer on every native platform as of Flutter 3.47, so nothing to enable. Web has no Impeller and uses the package's built-in WebGL2 backend.
- **Flutter GPU**: off by default and **must be enabled on every native platform**, not on web. Per the package page:
  - Dev run: `flutter run --enable-flutter-gpu`
  - iOS `ios/Runner/Info.plist` and macOS `macos/Runner/Info.plist`: `FLTEnableFlutterGPU` = `true`
  - Android `AndroidManifest.xml`, inside `<application>`: meta-data `io.flutter.embedding.android.EnableFlutterGPU` = `true`
  - Windows `windows/runner/main.cpp`: `project.set_enable_flutter_gpu(true);` (needs Flutter 3.47.1+)
  - Linux `linux/runner/my_application.cc`: `fl_dart_project_set_enable_flutter_gpu(project, TRUE);` (needs 3.47.1+)
  - Note: the project currently has `android`, `ios` and `macos` folders only. Windows, Linux and web platform folders must be added (`flutter create --platforms=windows,linux,web .`) for the desktop and web targets.
- **Importer build hook**: set up with `flutter pub add flutter_scene` then `dart run flutter_scene:init`. It writes `hook/build.dart` (calls `buildScenes` and `buildMaterials`), creates `flutter_scene_generated/` with a `.gitignore`, and adds it to `flutter: assets:`. It is only needed for `.glb`, `.fscene`, `.fmat` assets; the primitive-only milestones may not need it, but running init early is harmless and keeps the later `.glb` step simple. Runtime-only loading via `Node.fromGlbAsset` needs no hook. The pages do not mention `flutter config --enable-native-assets` or `native_assets_cli`; older package versions did, so treat that as outdated and verify.
- **Web**: supported with WebGL2 under both CanvasKit and Skwasm; no flags. No consolidated limitations list is published, and the package calls itself "pre-1.0 and evolving quickly". An experimental WebGPU backend exists and is not needed. Web is validated by a smoke milestone rather than assumed.
- **Rendering API** (from the package page, signatures not yet verified against API docs): `Scene`, `Node(mesh: Mesh(CuboidGeometry(...), PhysicallyBasedMaterial()))`, `SceneView(scene, camera: PerspectiveCamera(...))` or `cameraBuilder`, `OrthographicCamera` available. Node transform getters return copies, so assign back rather than mutate in place. Await `Scene.initializeStaticResources()` before creating geometry and materials.
- **Perspective**: top-down first. First/third-person is a later research spike.
- **Learning structure**: incremental milestones, each runnable and each documenting the concept it introduces.
- **State**: plain-Dart game loop + `GameCubit` for coarse UI state only.
- **Input and physics**: hand-rolled first, evaluate `flutter_scene_input` and `flutter_scene_rapier` later.
- **Where the code lives**: in the existing `zombie_shooter` project; the template's counter feature is replaced as milestones land.

## Open Questions

- Do the primitive-only milestones need the `hook/build.dart` at all, or should `flutter_scene:init` be deferred to the `.glb` milestone? (Leaning: run it early; confirm it does not break builds on web.)
- Does the Flutter GPU setting on Windows and Linux work reliably on 3.50.1 stable, and what is the CI/test story for GPU-dependent code (widget tests cannot render a `SceneView`; keep simulation logic pure Dart and test that)?
- Which on-screen virtual-stick approach for touch: hand-rolled with `GestureDetector`/`Listener`, or an existing package? Mobile layout needs a second thumb control for aiming (or auto-aim).
- Aiming in top-down: pointer ray cast onto the ground plane (raycast picking is mentioned in the docs) versus screen-space angle from the player. Verify the raycast API.
- Shooting without physics: projectile-versus-zombie collision via sphere distance checks, but how many entities before this needs spatial partitioning? Probably not for a sample (YAGNI).
- Performance targets on mobile and web (entity count, shadows) and use of `Scene.warmUp`.
- Is `l10n` kept for HUD strings (template already has it)? Probably yes.
- Platform order: which targets are validated at each milestone (suggest macOS first, then web and one mobile device by milestone 3).
- Which of the 0.24.x kit helpers (`package:flutter_scene/kit.dart`: camera boom, character controller, pooling) are worth adopting versus hand-writing for learning purposes.
- Future research spike: feasibility of switching to first- or third-person cameras (pointer lock on web and mobile, camera boom, touch look).
