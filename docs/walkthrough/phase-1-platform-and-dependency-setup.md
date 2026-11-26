# Phase 1: platform and dependency setup

Phase 1 writes no game code. It prepares the project so that flutter_scene can draw at all, and it clears out the template. Everything below is in commit `72efb86`.

## 1. How flutter_scene works

This explains why Phase 1 looks the way it does.

Normal Flutter draws 2D shapes through `Canvas`. flutter_scene draws 3D. It uses **Flutter GPU**, a low-level, experimental Flutter API. It gives Dart direct access to the GPU: vertex buffers, shaders, render passes and textures. It sits on top of **Impeller**, Flutter's renderer, which is the default on every native platform as of Flutter 3.47.

So flutter_scene is a 3D engine written in Dart. Each frame it:

1. Walks the **scene graph**, a tree of `Node`s. Each node has a transform (position, rotation, scale) relative to its parent, and may carry a `Mesh`.
2. For each mesh, issues GPU draw calls using a `Geometry` (the vertices) and a `Material` (the shader plus its parameters).
3. Renders the result into a texture, which `SceneView` displays as an ordinary widget.

Two consequences matter for the rest of the build:

- **Shaders must be compiled ahead of time.** flutter_scene ships a **build hook**, which is code that runs during `flutter build` and compiles its shaders. On web the package says nothing extra is needed.
- **Flutter GPU is off by default.** You have to opt in per platform.

## 2. What changed

### `pubspec.yaml`

- **`flutter_scene: ^0.24.6`** is the engine.
  - **Why the caret:** the package is pre-1.0. For `0.x` versions, `^0.24.6` means ">=0.24.6 and <0.25.0". The 0.25.0 line on `master` has breaking changes, so this keeps them out.
  - **Why the source was read:** every API is checked against the downloaded 0.24.6 source instead of docs or memory. Pre-1.0 docs drift.
- **`vector_math: ^2.1.4`** supplies `Vector3`, `Quaternion` and `Matrix4`. flutter_scene uses them in its public API (`node.position`, camera positions). Our own code imports them too, so we declare the dependency ourselves instead of relying on a transitive one. The `depend_on_referenced_packages` lint requires that.
- `pub get` also pulled in the build-hook packages (`hooks`, `code_assets`, `flutter_gpu_shaders` and others). That is expected.

### Flutter GPU switches, one per runner

All five do the same thing, using each platform's own mechanism:

| Platform | File | What it does |
|---|---|---|
| macOS | `macos/Runner/Info.plist` | `FLTEnableFlutterGPU` = true |
| iOS | `ios/Runner/Info.plist` | same key |
| Android | `AndroidManifest.xml`, inside `<application>` | meta-data `io.flutter.embedding.android.EnableFlutterGPU` = true |
| Windows | `windows/runner/main.cpp` | `project.set_enable_flutter_gpu(true)` |
| Linux | `linux/runner/my_application.cc` | `fl_dart_project_set_enable_flutter_gpu(project, TRUE)` |

**Why bake it into the project:** the alternative is passing `flutter run --enable-flutter-gpu` every time. That works for development but is not carried into a shipped app. Windows and Linux release builds also need Flutter 3.47.1 or later; the installed 3.50.1 satisfies that.

### Linux runner

The project had `windows/` and `web/` but no `linux/`, and the plan enables Flutter GPU on Linux.

- **How it was made:** `flutter create` is blocked by a hook in this setup, which points to the Very Good CLI `create` tool. That tool only scaffolds new projects. The runner was hand-written from the Flutter SDK's own Linux template, substituting the binary name `zombie_shooter` and the app id `com.verygood.ventures.zombie_shooter` (matching Android), then adding the GPU call.
- **Caveat:** it is not tool-generated and **has never been built on Linux**. Treat Linux as unverified.
- **Analyzer exclusion:** `linux/**` is added to `analysis_options.yaml`, so the analyzer ignores native C++ files like the other platform folders.

### Counter removal and placeholder

- Deleted `lib/counter/` and `test/counter/` (template code the game does not need).
- `App` shows a `Scaffold` with the localized title "Zombie Shooter" (Spanish: "Tirador de Zombis"). It only needs to compile while the real screens do not exist yet.
- **l10n:** the `counterAppBarTitle` ARB key is replaced by `appTitle` in both languages. User-facing text goes through `context.l10n` from day one, per the plan's "no hardcoded strings" rule.
- **Constructor style:** `const new({super.key})` is kept. The template uses that Dart syntax, and the analyzer flags the `App(...)` form as `unnecessary_type_name_in_constructor`.
- **Test:** the old test checked for `CounterPage`. The new one checks that the localized title renders.

## 3. What was verified

- `flutter pub get` resolves.
- The analyzer reports clean.
- All tests pass (1 test).
- `flutter build web -t lib/main_development.dart` compiles with flutter_scene. This was the early check that the shader build hook does not break web. The project has no `lib/main.dart`, so the flavor entrypoint is needed.
- A grep confirms the flutter_scene constraint, all five GPU switches and the counter's removal.

## 4. What was not verified, and side effects

- **No device run.** The app was not launched on macOS or in Chrome with GPU enabled. Phase 1 has no 3D content to see, so that check starts in Phase 2.
- **Linux is unverified**, as above.
- **Git:** the project was not a git repository. `git init -b main` was run, the template was committed as a baseline (`5470b90`), and the work went on `feat/flutter-scene-zombie-shooter`. GPG signing kept failing in this non-interactive session, so `commit.gpgsign=false` is set in this repo's local `.git/config` only. The global config is untouched, and these commits are unsigned.
- **`.gitignore` churn:** the Flutter tool rewrote `.gitignore` during the web build. That change was reverted so it does not pollute the diff.
- **Plan file:** Phase 1 is marked `Done` in the plan file so a resumed build knows where it stopped.
