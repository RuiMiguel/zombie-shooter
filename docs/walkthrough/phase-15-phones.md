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

- **Model animations.** `RenderQuality.animateNodes` decides whether the walk cycles stored in the .glb files play. Every animated node is updated each frame, so it is an experiment switch, on by default. Turned off, the zombies stay in their rest pose, and the HUD shows whether many zombies still cost frames. `_zombieNode` skips `clip.play()` and `_animatePlayer` returns early when it is false.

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
- **Shadows.** `RenderQuality.shadows` is false on phones, and it is only the starting value: the menu has a **Shadows** switch (`SettingsCubit`), so a fast phone can turn them on. The choice applies from the next run and is forgotten when the app closes. A shadow draws every wall and character a second time, into the shadow map. In a profile on an Android phone the shadow pass took about 5% of the sampled time, but that leaves out its cost on the GPU (see section 5). Flip the switch to compare.

## What to try next

Not done in this phase, in order of how much I would expect them to help if the numbers are still low:

1. Turning off anti-aliasing on phones (`Scene.antiAliasingMode`).
2. Fewer zombies or bones: each zombie is one skinned mesh, but its 19 bones are animated every frame. A lower `Spawner.maxZombies` for phones, or a simpler skeleton.
3. Less per-frame work in the simulation: the separation step does 12 passes over every pair of zombies, and `EntityNodes.sync` rebuilds a set and a list every frame.
4. `flutter build web --wasm`, which is usually faster than the default build. GitHub Pages cannot send the headers multi-threading needs, so expect a smaller gain.

## Tests

- `arena_test.dart`: the height formula (wide screens keep 30, a phone shows exactly 20 units, nonsense aspect ratios keep the default) and `fitArenaCamera` (portrait raises it, landscape puts it back, an empty size is ignored).
- `render_quality_test.dart`: phones and desktops, and the pixel ratio cap.
- `fps_counter_test.dart`: the counter's half-second window.
- `screens_test.dart` and `accessibility_test.dart`: the HUD leaves the rate out without a counter, shows and follows one, and keeps it out of what a screen reader reads.
- `game_view_test.dart`: a portrait view raises the camera, a landscape view does not, and the HUD shows the measured rate.

## Not verified

The game has since run on one Android phone (see section 5). Not checked: whether 20 units across is the right amount of arena for a phone, whether the fog looks too dark at the higher camera, whether the stick and the overlays sit well around the notch and gesture bar, how much the pixel ratio and the shadows switch help, and iOS.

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

## 5. On an Android phone: what running it showed

### Building for it

Flutter 3.50 refused the project's Android tools. It needs at least Gradle 9.3.1, Android Gradle Plugin 9.1.1 and Kotlin 2.4.10. The project uses Gradle 9.6.0 with the other two at those minimums, and `android/app/build.gradle.kts` changed with them: `kotlinOptions` became `kotlin { compilerOptions { ... } }`, and the ProGuard file is now `proguard-android-optimize.txt`. Flutter already warns that plugin versions below 9.3.1 and Kotlin below 2.4.20 will be dropped.

Measure with a **profile** build: a debug build is much slower, and a release build needs the signing keystore.

```sh
flutter build apk --profile --flavor production -t lib/main_production.dart --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-production-profile.apk
```

To record a CPU profile of an installed build, start it with the profiler on, or `getCpuSamples` answers "Profiler is disabled":

```sh
adb shell am start -n com.verygood.ventures.zombie_shooter/.MainActivity --ez enable-dart-profiling true
```

The address of the Dart VM service is printed in `adb logcat`; `adb forward` makes it reachable from the computer.

### What the profile said

The phone (Android 12) ran at about 30 to 40 fps, fewer the bigger the crowd. The app's main thread was busy about 80% of the time, and it is the thread that animates, prepares every draw call and hands it to the GPU, so **CPU work is a large part of the cost**. The GPU itself was not measured: the thread that was mostly idle (`raster`) says nothing about it. Lowering `maxPixelRatio` to 1.0, with shadows off, changed nothing visible: both held 60 fps, and 50 to 60 with a big crowd. So the number of pixels is not what limits this phone, and 1.5 stays.

The shadows were what mattered. Flipping the menu's Shadows switch in the same build, on a OnePlus Nord:

| Shadows | Few zombies | Big crowd |
| --- | --- | --- |
| Off | 60 fps | 50 to 60 fps |
| On | 30 to 40 fps | about 20 fps |

These are readings from the HUD by eye, not a controlled benchmark, but the gap is large. It is much more than the 5% of CPU samples below suggests, because that figure leaves out what shadows cost the GPU. Cheaper shadows not tried yet: a smaller shadow map, or only walls and the player casting them.

Of the sampled time, roughly:

| Work | Share |
| --- | --- |
| Drawing the 3D scene (includes the shadows) | 31% |
| Handling touches | 13% |
| Advancing the scene before drawing (includes animation) | 9% |
| Animating the models | 6% |
| Shadow pass alone | 5% |

The rows overlap, so they do not add up. This was measured with shadows on and before the audio position polling was removed.

### Two false alarms

- **"Freezes" of up to a second** came about every 19 seconds: that was the script recording the profile, which pauses the app while it collects. Check for a stutter again with nothing attached before believing it.
- **"A memory leak"**: the Dart heap climbed from 18 MB to 159 MB in two minutes. Asking for the allocation profile with `gc=true`, which cleans up first, showed it flat at about 15 MB. It was garbage not yet collected, not a leak.
