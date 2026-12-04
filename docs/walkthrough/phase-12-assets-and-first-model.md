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

At this point only the basic zombie uses the model; the others were still colored capsules. Every type has its own model now (see phase 13).

## Zombies now face where they walk

A capsule looks the same from every side; a model does not. `Zombie.heading` (radians around the vertical axis, 0 = looking along +Z) is set in `chase` from the direction of travel, and `syncZombieNode` applies it as the node's rotation. It stays unchanged while the zombie does not move. The capsule zombies rotate too, which is invisible.

## The model

`tools/models/blender_zombie.py` builds the zombie inside Blender and exports `assets/models/zombie.glb`. It runs without opening a window:

```bash
/Applications/Blender.app/Contents/MacOS/Blender -b -P tools/models/blender_zombie.py
```

Add `-- --render /tmp/zombie.png` to also write a preview image, or `-- --save tools/models/zombie.blend` to save a Blender file you can open and sculpt by hand. `tools/models/zombie.blend` is that file.

The zombie is about 1.6 m tall and made of tapered boxes and small cones with flat shading: big head, brown flat-top hair, heavy brow, glowing orange eyes (an emissive material), teal torn-hem shirt, dark trousers with a patch on one knee, and arms reaching forward with four fingers and a thumb on each hand. The script joins the boxes of each part into one mesh with one material slot per color, so a zombie is six meshes instead of seventy.

It is a blocky, stylized take on a hand-modelled character, not a sculpted one. For a smoother look, open `zombie.blend` and edit it (subdivide, bevel, sculpt), then export as described below.

## The walk animation

The movement lives in the `.glb`, not in Dart. glTF files can carry keyframe animations, and `blender_zombie.py` creates one:

- The zombie is split into parts: `leg_l`, `leg_r`, `arm_l`, `arm_r`, `jaw` and one static `body`. Each moving part is a separate node whose origin sits on its joint (hip, shoulder, hinge of the jaw), so rotating it swings it from there.
- A one-second loop (24 frames) keys their rotation: legs swing 28 degrees in opposite directions, arms swing 9 degrees against the legs on top of their reaching pose, and the jaw opens and closes twice. The last frame equals the first so the loop has no jump.
- The exporter writes it as one animation with five channels (`export_animation_mode='ACTIVE_ACTIONS'`).

Dart cannot skip one step: nothing plays an animation by itself. `_playWalk` in `scene_factory.dart` finds the model's first animation, makes a clip with `createAnimationClip`, sets `loop` and calls `play`. That is the whole of it; the engine advances the clip every frame and nothing in Dart moves a limb. It also starts each zombie at a random point of the cycle so they do not step in unison. The clip binds to nodes by name, so the part names above must stay the same.

To change the movement, edit `animate` in the script (angles, timing) or open `zombie.blend`, change the keyframes in the Timeline and export again. To preview a pose without opening Blender: `-- --render /tmp/z.png --frame 7`.

Cost: the zombie is now six nodes instead of one mesh, so fifty zombies are about three hundred nodes. That is fine for this game; fewer parts would be cheaper.

## The brute

`tools/models/blender_brute.py` builds `assets/models/brute.glb` (and `tools/models/brute.blend`), a short, heavy blue zombie: big round head with a heavy brow and gap-toothed grin, torn tan shirt, ragged black shorts, bare feet with toes, thick arms. Its shapes are rounded low-poly blobs (`ellipsoid` and `blob_between` in `common.py`) instead of boxes. It has the same part names and a walk cycle of the same kind, but slower: 36 frames (1.5 s) with a smaller swing, so it moves like something heavy.

The helpers both scripts share are in `tools/models/common.py`: building shapes, joining parts, keying the walk and exporting. A new model script only describes its shapes and passes its pivots and walk numbers to `finish`.

In the game, `scene_factory.dart` has two small maps: which `.glb` each zombie type uses, and how much to scale it. Adding a model for a type is a new `.glb`, one line in each map, and nothing else.

**Update:** the Python scripts (`blender_zombie.py`, `blender_brute.py` and `common.py`) were later deleted. The `.blend` files in `tools/models/` are now the source of truth: open one in Blender, edit it and export the `.glb` as described below. Anything that says "run the script" above is how the first versions were made.

## Editing it by hand in Blender

1. Model at real size: about 1.6 m tall, origin at the feet, facing the **front view** (numpad 1, looking along +Y, so the model faces -Y).
2. Give each color its own material with a Principled BSDF. Keep Metallic at 0.
3. Apply scale and rotation (Ctrl+A, All Transforms).
4. File, Export, glTF 2.0. Choose the **glTF Binary (.glb)** format, tick Apply Modifiers, leave "+Y Up" on. Blender's -Y front becomes glTF's +Z front.
5. Save it over `assets/models/zombie.glb` and rebuild. The code does not change.

Keep the polygon count low (a few thousand triangles at most for something that appears 50 times).

## Not verified

- I rendered the model and a mid-step pose in Blender (workbench preview) but did not see either in the running game. The clip's playback in the engine, the speed of the cycle against the zombie's walking speed (feet may slide) and whether the clone binds by name are unchecked, so its in-game look, lighting and scale are unchecked. The web build compiles and the hook converts the file, so it is a valid glTF. Whether it faces the way it walks, and whether 1.2 is the right scale, needs a look. The first run showed it walking backwards: a Blender model facing -Y arrives in the scene facing -Z, so `_modelNode` turns the model half a turn inside its wrapper node. A model exported differently needs a different turn there.
- The cloned model is not covered by tests: `scene_factory.dart` needs a GPU and is excluded from coverage. `heading` and the rotation in `syncZombieNode` are tested.
- Only the web build was compiled here. The other platforms' converted assets come from the same hook, but were not built.
