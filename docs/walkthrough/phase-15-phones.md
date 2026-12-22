# Phase 15: running on a phone

The web version on a phone (tested target: Chrome on Android 12) looked wrong and ran slowly. Two different problems, so two groups of changes: the screen shape, and how much the renderer is asked to draw. There is also a small frames-per-second readout, so the next round of tuning uses numbers.

## 1. The screen shape

### The camera was built for a landscape window

`buildArenaCamera` puts the camera 30 units above the arena with a fixed 45 degree **vertical** field of view. The horizontal field of view comes from the aspect ratio, so the width of ground on screen is

```
width = 2 * height * tan(fov / 2) * aspectRatio
```

On a landscape window that is more than enough. On a phone held upright (360 by 780, an aspect ratio of 0.46) it is only about 12 units across a 30-unit arena. Zombies spawn at the arena's edge and walk in from outside the picture.

`arenaCameraHeightFor(aspectRatio, fovRadiansY:)` solves the same formula for the height, so at least `arenaMinVisibleWidth` (20 units) always fits across, and never goes below the default 30:

| View | Aspect ratio | Camera height | Ground shown across |
| --- | --- | --- | --- |
| Landscape 16:9 | 1.78 | 30 (default) | about 22 |
| Portrait phone | 0.46 | about 52 | 20 |

`fitArenaCamera(camera, viewSize)` applies it, and `GameView` calls it from its `LayoutBuilder`, so it also reacts to rotating the phone. The camera is the one object shared by rendering and aiming, so a tap lands where it looks like it does at either height. A view with no size yet is ignored.

Side effects of a higher camera: things are smaller on screen, and the exponential fog (which grows with distance) darkens the ground a little more. The sun's shadow range went from 60 to 70 units so the far corners of the arena still get shadows.

### The page itself

`web/index.html` had no viewport tag, so a phone browser may lay the page out at a desktop width and shrink it. It now has `width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover`, and `overscroll-behavior: none`, so dragging the virtual stick down does not trigger Chrome's pull to refresh and reload the game.

The camera also leans back from straight down by `arenaCameraTilt` (0.4 radians, about 23 degrees), so the sides of the characters show. `arenaCameraPosition(height)` gives the position for any height, and both `buildArenaCamera` and `fitArenaCamera` use it. The width rule is measured at the center of the screen; with the lean, the ground along the bottom edge shows about 15% less.

## 2. Drawing less on a phone

### `RenderQuality`

`lib/game/view/render_quality.dart` holds the settings, and `RenderQuality.forPlatform` picks them:

| Platform | `maxPixelRatio` | `maxFrameRate` |
| --- | --- | --- |
| Android, iOS, Fuchsia (including Chrome on a phone: on the web Flutter reports the platform of the browser) | 1.5 | none (a 30 cap was tried first and is off while measuring) |
| Everything else | 2 | none (every refresh) |

- **Pixel ratio.** `SceneView` draws at the device pixel ratio by default, and a phone reports 3. That shades nine times the pixels of a plain screen, and the fill rate is what a phone's GPU is worst at. Capped at 1.5 it shades a quarter of that, and on a small screen the difference is hard to see. `pixelRatioFor(devicePixelRatio)` is `min(devicePixelRatio, maxPixelRatio)`.
- **Frame rate.** `SceneView.maxFrameRate: 30` renders every second refresh on a 60 Hz screen. It is **off for now** (`RenderQuality.maxFrameRate` is null on phones) so the HUD shows what the device really manages; set it back in `RenderQuality.forPlatform` if the phone needs the headroom. The simulation uses the real time between frames, so the game runs at the same speed, only drawn less often. It also saves battery.

`scene_factory.dart` passes both to `SceneView`. If a phone handles 60 fps comfortably, raise `maxFrameRate` in `RenderQuality.forPlatform`.

- **Model animations.** `RenderQuality.animateNodes` decides whether the walk cycles stored in the .glb files play. Every animated node is updated each frame, so it is an experiment switch: with it off on phones (as it is now), the zombies stay in their rest pose, and the HUD shows whether many zombies still cost frames. `_zombieNode` skips `clip.play()` and `_animatePlayer` returns early when it is false.

## 2b. Skinned models: one mesh, one animation

Turning the walk cycles off lifted a phone from 30 to 60 fps with a crowd, so the animation was the cost. The models were six separate meshes per zombie (body, two arms, two legs, jaw), each with its **own** animation. Every frame the engine sampled six clips and moved six nodes, then refreshed six sets of render items, for every zombie.

The models are now **skinned**: one mesh, a skeleton with a bone per old part, and a single `walk` animation that moves the bones. The vertices are bent by the GPU (the engine uploads the bone matrices as a texture and the vertex shader blends them), and each zombie is one draw call instead of six.

How the conversion was done (in Blender 5.3, with a script run once and not kept; the `.blend` files in `tools/models/` are now the skinned versions):

1. Sample every part's world matrix at every frame of its animation (24 fps, the frame range of the actions).
2. Bake each part's rest pose into its vertices and give all its vertices a weight of 1.0 on a vertex group named after the part.
3. Create an armature with one bone per part, with its head at the part's origin.
4. Join all the parts into one mesh with an armature modifier.
5. For each frame set each bone's pose to `delta @ rest`, where `delta` is the part's world matrix at that frame times the inverse of its rest matrix, and keyframe it into one action called `walk`.
6. Export a glTF binary with animations and skins on.

Check: for each of the four models, the evaluated vertex positions of the skinned version equal the originals at frames 1, 7, 13 and 19.

The Dart code did not change. `_walkClips` makes one looping clip for each animation in the file, and there is now one instead of five. The CPU still samples that clip (six bones, not six nodes with render items), but no longer once per limb, and the deformation is on the GPU.

## 3. Measuring: the frame rate in the HUD

`FpsCounter` (`lib/game/view/fps_counter.dart`) counts frames and, twice a second, works out frames per second from the frames and the time they took. `GameView` owns one and feeds it from the scene's tick (including while paused, since the scene keeps drawing).

The `Hud` takes the counter and shows it as a third line under the score and health, in a smaller font (`fpsLabel` in the English and Spanish ARB files, "{fps} fps"). It is always there, on every platform: there is no flag or setting to turn it on.

- The text sits in its own `ValueListenableBuilder`, so only that line rebuilds, twice a second. The rest of the HUD still rebuilds only when the score or health change.
- It is wrapped in `ExcludeSemantics`: it is a debugging aid, and a screen reader should not read "30 fps" with the score.
- The counter is optional (`Hud(fps: ...)`), so a `Hud` built without one shows only score and health.

Without a frame cap, a good reading is the display's refresh rate (60 on most phones); a lower number is how much the device is struggling.
- **Shadows.** `RenderQuality.shadows` is false on phones, and it is only the starting value: the menu has a **Shadows** switch (`SettingsCubit`), so a fast phone can turn them on. The choice applies from the next run and is forgotten when the app closes. A shadow draws every wall and character a second time, into the shadow map. In a profile on an Android phone the shadow pass took about 5% of the sampled time, so expect a modest gain. Flip the switch to compare.

## What to try next

Not done in this phase, in order of how much I would expect them to help if the numbers are still low:

1. Turning off anti-aliasing on phones (`Scene.antiAliasingMode`).
2. Fewer nodes: each zombie model is about six parts (legs, arms, jaw, body), so fifty zombies are about three hundred nodes. A lighter model or a lower `Spawner.maxZombies` for phones.
3. Less per-frame work in the simulation: the separation step does 12 passes over every pair of zombies, and `EntityNodes.sync` rebuilds a set and a list every frame.
4. `flutter build web --wasm`, which is usually faster than the default build. GitHub Pages cannot send the headers multi-threading needs, so expect a smaller gain.

## Tests

- `arena_test.dart`: the height formula (wide screens keep 30, a phone shows exactly 20 units, nonsense aspect ratios keep the default) and `fitArenaCamera` (portrait raises it, landscape puts it back, an empty size is ignored).
- `render_quality_test.dart`: phones and desktops, and the pixel ratio cap.
- `fps_counter_test.dart`: the counter's half-second window.
- `screens_test.dart` and `accessibility_test.dart`: the HUD leaves the rate out without a counter, shows and follows one, and keeps it out of what a screen reader reads.
- `game_view_test.dart`: a portrait view raises the camera, a landscape view does not, and the HUD shows the measured rate.

## Not verified

None of this has run on a phone. The tests check the numbers and the wiring, and the release build compiles. Not checked: how much the pixel ratio and frame cap help, whether 20 units across is the right amount of arena for a phone, whether the fog looks too dark at the higher camera, and whether the stick and the overlays sit well in portrait with the phone's notch and gesture bar.


## 4. Animations chosen by components: walk, hit, die

With one skinned mesh per model, a zombie can carry several animations. Each rig now has three actions in the same `.glb`: `walk`, `hit` (the body leans back about 0.4 radians from the hips and returns, nine frames) and `die` (it falls backward from the heels onto its back and stays down, thirteen frames, lifted so it rests on the ground and not in it). The models face -Y in Blender (the eyes, mouth and hands are on that side), so "back" is +Y; the first version of these two actions leaned forward until a check of where the face was caught it.

Which animation shows is decided by flutter_scene **components**, one file each, instead of private helpers inside `scene_factory.dart`:

- **`ZombieAnimator`** (`zombie_animator.dart`) is a `Component` on each zombie's node. It builds the zombie's `walk`, `hit` and `die` clips from the model and, every frame (the engine calls a component before it advances the node's animations), sets their blend weights from the zombie's state. It restarts the flinch when a new hit raises the timer, also in the middle of a flinch.
- **`PlayerAnimator`** (`player_animator.dart`) does the soldier's walk: it plays the `walk` clip only while the player's position changes.
- **`clipNamed`** (`animation_clips.dart`) finds an animation by name in a model and, with `fitTo`, scales it to a number of seconds, so the game decides how long a flinch or a fall lasts and not the frame count in Blender.
- **`hitBlendFor` and `dieBlendFor`** (`animation_blend.dart`, tested) are the pure part: how much of the flinch or the fall to show, with a short fade at the edges so the walk does not snap.

The simulation only exposes facts, and knows nothing about clips:

- `Zombie.hitTimer` is set to `Zombie.hitReaction` (0.35 s) when a bullet hurts it without killing it.
- When a bullet kills it, `deathTimer` is set to `Zombie.deathDuration` (1 s) and the zombie moves from `Simulation.zombies` to `Simulation.corpses`. Corpses take no part in the rules (not in collisions, not counted by the spawner) and are dropped when the timer ends. The fall itself takes `Zombie.fallDuration` (0.5 s); the rest of the time it lies still.
- The scene draws `zombies` and `corpses`; with model animations off (`RenderQuality.animateNodes`) it draws only `zombies`, since a corpse that cannot fall would just stand there.

Not checked in the running game: how the lean and the fall look, and whether a cloned zombie keeps all three clips.

### Only the clips in use are attached

flutter_scene samples every clip attached to a model on every frame, including clips at weight 0 (`AnimationPlayer.update` has no shortcut for them). With `walk`, `hit` and `die` all attached, a walking zombie paid for three clips and used one. `ZombieAnimator` now keeps only `walk`, attaches `hit` when a hit starts and removes it when the reaction ends, and on death attaches `die` and removes the rest.

This is not something a T-pose does. The rest pose of a skinned model (a T-pose for the new zombie) is stored once, as the inverse bind matrices, and costs the same per frame whatever the pose. A T-pose helps the authoring: straight, symmetric limbs are easy to weight, to mirror, to pose from and to retarget animations onto. The frame cost comes from draw calls, the number of animated bones, the number of attached clips and the number of zombies.

