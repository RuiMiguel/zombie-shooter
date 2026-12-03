# Phase 12: the asset pipeline and the first model

Until now every shape was built in code. This phase loads a real model file: the basic zombie.

## The asset pipeline

`dart run flutter_scene:init --no-skills` set the project up. It created or changed:

- `hook/build.dart`: a Dart build hook. When Flutter builds the app, it converts every `.glb` (and `.fscene`, `.fmat` and image) under `assets/` into the engine's own format. You never run it by hand.
- `flutter_scene_generated/`: where the converted files land. Its `.gitignore` keeps the output out of git, because converted files are tied to the Flutter engine that built them.
- `pubspec.yaml`: lists `flutter_scene_generated/` and one folder per graphics backend (Metal on iOS and macOS, OpenGL ES or Vulkan elsewhere) under `flutter: assets:`. Don't add `assets/models/` yourself.
- `hooks` as a dependency, which `hook/build.dart` imports.

The result is `flutter_scene_generated/scene.zombie.<hash>.fsceneb` after a build.

## Loading it

In `scene_factory.dart`:

```dart
final zombieModel = await loadScene('assets/models/zombie.glb');
```

`loadScene` takes the source path, not the generated one. It returns a `Node` tree. Each basic zombie gets `zombieModel.clone()`, which makes a new node tree but shares the geometry and materials on the GPU, so a hundred zombies cost one model.

The model's origin is at its feet, but the simulation places nodes at capsule-center height. `_modelNode` wraps the model in a plain `Node` (the one `syncZombieNode` moves) and shifts the model down by that height, so it stands on the ground. It also scales the model by 1.2 to fill the collision circle.

Only the basic zombie uses the model. Fast and brute are still colored capsules, because the model has fixed colors and a type's color is how you tell them apart. Tinting per type is a later step.

## Zombies now face where they walk

A capsule looks the same from every side; a model does not. `Zombie.heading` (radians around the vertical axis, 0 = looking along +Z) is set in `chase` from the direction of travel, and `syncZombieNode` applies it as the node's rotation. It stays unchanged while the zombie does not move. The capsule zombies rotate too, which is invisible.

## The model

`tools/models/make_zombie.py` writes `assets/models/zombie.glb`: a low-poly zombie from six boxes (legs, torso, head, two arms held out front) with three materials. It needs only Python's standard library:

```bash
python3 tools/models/make_zombie.py
```

Blender was not installed here, so this script is a stand-in for a hand-made model. Its conventions are the ones a Blender export must follow: meters, +Y up, feet at y = 0, facing +Z, one material per color.

## Making your own in Blender

1. Model at real size: about 1.6 m tall, origin at the feet, facing the **front view** (numpad 1, looking along +Y, so the model faces -Y).
2. Give each color its own material with a Principled BSDF. Keep Metallic at 0.
3. Apply scale and rotation (Ctrl+A, All Transforms).
4. File, Export, glTF 2.0. Choose the **glTF Binary (.glb)** format, tick Apply Modifiers, leave "+Y Up" on. Blender's -Y front becomes glTF's +Z front.
5. Save it over `assets/models/zombie.glb` and rebuild. The code does not change.

Keep the polygon count low (a few thousand triangles at most for something that appears 50 times).

## Not verified

- I did not see the model in the running game. The web build compiles and the hook converts the file, so it is a valid glTF. Whether it faces the way it walks, and whether 1.2 is the right scale, needs a look. If it walks backwards, change the heading by half a turn in `syncZombieNode`.
- The cloned model is not covered by tests: `scene_factory.dart` needs a GPU and is excluded from coverage. `heading` and the rotation in `syncZombieNode` are tested.
- Only the web build was compiled here. The other platforms' converted assets come from the same hook, but were not built.
