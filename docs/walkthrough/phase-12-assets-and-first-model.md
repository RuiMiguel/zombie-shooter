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

`tools/models/blender_zombie.py` builds the zombie inside Blender and exports `assets/models/zombie.glb`. It runs without opening a window:

```bash
/Applications/Blender.app/Contents/MacOS/Blender -b -P tools/models/blender_zombie.py
```

Add `-- --render /tmp/zombie.png` to also write a preview image, or `-- --save tools/models/zombie.blend` to save a Blender file you can open and sculpt by hand. `tools/models/zombie.blend` is that file.

The zombie is about 1.6 m tall and made of tapered boxes and small cones with flat shading: big head, brown flat-top hair, heavy brow, glowing orange eyes (an emissive material), teal torn-hem shirt, dark trousers with a patch on one knee, and arms reaching forward with four fingers and a thumb on each hand. The script joins all parts of the same material into one mesh, so a zombie draws in about ten calls instead of seventy.

It is a blocky, stylized take on a hand-modelled character, not a sculpted one. For a smoother look, open `zombie.blend` and edit it (subdivide, bevel, sculpt), then export as described below.

## Editing it by hand in Blender

1. Model at real size: about 1.6 m tall, origin at the feet, facing the **front view** (numpad 1, looking along +Y, so the model faces -Y).
2. Give each color its own material with a Principled BSDF. Keep Metallic at 0.
3. Apply scale and rotation (Ctrl+A, All Transforms).
4. File, Export, glTF 2.0. Choose the **glTF Binary (.glb)** format, tick Apply Modifiers, leave "+Y Up" on. Blender's -Y front becomes glTF's +Z front.
5. Save it over `assets/models/zombie.glb` and rebuild. The code does not change.

Keep the polygon count low (a few thousand triangles at most for something that appears 50 times).

## Not verified

- I rendered the model in Blender (workbench preview) but did not see it in the running game, so its in-game look, lighting and scale are unchecked. The web build compiles and the hook converts the file, so it is a valid glTF. Whether it faces the way it walks, and whether 1.2 is the right scale, needs a look. The first run showed it walking backwards: a Blender model facing -Y arrives in the scene facing -Z, so `_modelNode` turns the model half a turn inside its wrapper node. A model exported differently needs a different turn there.
- The cloned model is not covered by tests: `scene_factory.dart` needs a GPU and is excluded from coverage. `heading` and the rotation in `syncZombieNode` are tested.
- Only the web build was compiled here. The other platforms' converted assets come from the same hook, but were not built.
