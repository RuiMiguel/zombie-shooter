# Phase 16: rigged models and animation

Every character is now a skinned model on the same skeleton, with three animations made in Blender and chosen in code. This page describes the models, how the animation works, how to look at it in Blender and what is still weak. It replaces what section 4 of [phase 15](phase-15-phones.md) says about the models themselves.

## 1. The models

One file per character, made with Blender 5.3 scripts that were run once and not kept, so the `.blend` files are the source of truth.

| Character | Source | Game asset | Triangles | Walk cycle | Look |
|---|---|---|---|---|---|
| Zombie | `tools/models/zombie.blend` | `assets/models/zombie.glb` | 2,486 | 1.0 s | Green, teal shirt, lopsided wounds |
| Brute | `tools/models/brute.blend` | `assets/models/brute.glb` | 2,260 | 1.5 s | Blue, big belly, tusks, heavy sway |
| Fast | `tools/models/fast.blend` | `assets/models/fast.glb` | 835 | 0.67 s | Small, hunched run, glowing eyes |
| Player | `tools/models/player.blend` | `assets/models/player.glb` | 2,138 | 1.0 s | Soldier aiming a rifle held in the right hand |

Each one is **one mesh with one material**, so one draw call. Colors come from a small palette texture packed in the file. Z is up, the feet are at the origin and the character faces -Y in Blender.

## 2. The skeleton and the T-pose

All four share an armature called `rig` with 19 bones:

```
root > hips > spine > chest > neck > head > jaw
chest > upper_arm > forearm > hand        (_l and _r)
hips  > thigh > shin > foot               (_l and _r)
```

`root` does not deform the mesh. Each vertex follows at most 4 bones, each with a weight, which is what makes elbows and knees bend smoothly.

The **T-pose** is the rest pose: the shape the mesh was built in, arms straight out. An animation does not store shapes, only how each bone moves away from there. It helps the authoring (straight limbs are easy to weight, mirror, pose and retarget onto) and has no effect on the frame rate, because the rest pose costs the same per frame whatever it is.

In Blender, select `rig`, open the armature's data tab and choose **Rest Position** to see it.

## 3. The animations

| Action | Frames at 24 fps | Plays | What it does |
|---|---|---|---|
| `walk` | 17 to 37, depending on the character | looping | The character's gait. The player's keeps the rifle aimed |
| `hit` | 9 | once | The body recoils backward |
| `die` | 13 | once | It falls backward and stays down |

Each animation has 19 channels: a rotation for 18 bones and the position of the hips.

## 4. How it works in the game

The simulation only states facts and knows nothing about animations:

- A bullet that hurts a zombie without killing it sets `Zombie.hitTimer` (0.35 s). Basic zombies take 2 bullets, brutes 5 and fast ones 1.
- A bullet that kills it sets `deathTimer` (1 s) and moves it from `Simulation.zombies` to `Simulation.corpses`, which take no part in the rules.

The view turns those facts into clips:

- `ZombieAnimator` (a flutter_scene `Component` on each zombie) walks, blends `hit` over the walk and replaces both with `die`.
- `PlayerAnimator` plays `walk` only while the player moves. The player's `hit` and `die` are in the model but not used yet.
- `clipNamed` scales a clip to the time the game wants: the flinch lasts `Zombie.hitReaction` and the fall `Zombie.fallDuration`, whatever their frame count.
- `hitBlendFor` and `dieBlendFor` fade a clip in (and the flinch out) so the walk does not snap.

Only the clips in use are attached to a model, because the engine samples every attached clip each frame, even at weight 0. A walking zombie carries `walk` alone.

On each frame the engine works out the bone positions on the CPU, and the GPU bends the mesh to follow them.

## 5. Looking at it in Blender

Files open with `walk` selected and the 3D views in Material Preview, so the colors show (press **Z** over the view to change it).

1. Click `rig` in the Outliner.
2. Open the **Animation** tab.
3. Set the Dope Sheet mode to **Action Editor**.
4. Pick `walk`, `hit` or `die` in the action dropdown.
5. Set Start to 0 and End as below, then press Space over the 3D view.

| Character | `walk` | `hit` | `die` |
|---|---|---|---|
| Zombie | 24 | 8 | 12 |
| Brute | 36 | 8 | 12 |
| Fast | 16 | 8 | 12 |
| Player | 24 | 8 | 12 |

The files hold no camera or lights, so F12 does not give a useful render.

### Exporting after a change

1. Keep the three NLA tracks. They are muted so they do not mix with the action being edited, and they still export.
2. Make `walk` the active action and go to frame 0: the pose on screen is stored as the model's pose when nothing animates it.
3. **File > Export > glTF 2.0 (.glb)** with skinning and animation on and animation mode **Actions**, over `assets/models/<name>.glb`.
4. Keep the names `walk`, `hit` and `die`: the code looks them up.

## 6. Not checked, and known weaknesses

The models were judged from Blender renders. They have not been checked running in the game, and the frame rate with a crowd has not been measured: there are fewer draw calls than before (7 to 10 per model) but many more bones (3 to 6 before).

- Feet slide: the walks are not matched to the movement speed.
- Glowing eyes stay lit after death.
- From straight above the zombie's and fast one's heads hide much of the body.
- The brute's arms swing wider than its collision circle.
- The player can stop mid-step with a foot lifted.
- Wounds are flat shapes just above the surface and might flicker.
