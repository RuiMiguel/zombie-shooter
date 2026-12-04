# Phase 13: collision rules and character models

Two things happen in this phase. The collision rules grow from "who gets hurt" into "who gets pushed", so nothing overlaps and the player can be blocked or shoved. And every character gets a model: a soldier for the player, a small one for the fast zombie, a bigger brute.

## The rules in one table

| Situation | What happens |
| --- | --- |
| Two zombies overlap | Both are pushed apart, half each. Neither is hurt. |
| A zombie touches a wall or the player touches a wall | The character is pushed out of the wall. |
| A bullet touches a wall | The bullet is used up. |
| A bullet touches a zombie | The bullet is used up, the zombie loses 1 health (only the deepest overlap counts). |
| A zombie touches the player | The player loses the zombie's contact damage, once per 0.5 s. Then whoever is less solid is pushed out (see below). |

Nothing ever damages a zombie except a bullet. The player deals no damage, and zombies do not hurt each other.

## 1. Zombies do not overlap each other

`Collisions.separate(zombies)` is a separate step, not one of the hit rules, because nobody is hit: no `onHit` call, no damage. It walks every pair and, when two circles overlap, pushes each apart by half the depth. One sweep can leave a crowd slightly overlapping (fixing one pair pushes into the next), so it sweeps `separationPasses` (12) times. A pile of six zombies dropped on one spot ends up about 90% apart in one frame and finishes over the next frames.

`Simulation.step` calls it right after the zombies move and before `_collide`, so the wall rules that follow can push a zombie back out if the separation shoved it into a wall.

## 2. Solidity: who gets pushed

Phase 9 had a flag, `blocksMovement`: only walls had it, and anything touching a wall was pushed out. That cannot say "the brute pushes the player but the player pushes the fast zombie". It became a number, `Hittable.solidity`:

| Thing | Solidity |
| --- | --- |
| Bullet | -1 |
| Fast zombie | 0 |
| Player | 2 |
| Basic zombie | 2 |
| Brute | 3 |
| Wall | 4 |

When two things overlap after a hit, the one with the **lower** solidity is moved out by the whole overlap. So the player shoves a fast zombie aside, a brute shoves the player, and nothing shoves a wall. A bullet is the lowest so it never counts as the pusher; it has no `pushOut` anyway, because it is used up instead.

Zombie solidity is data on `ZombieType` (`solidity: 0 / 2 / 3`), like speed and health, so a new type picks its rank. `Hittable.solidity` is abstract: every kind of thing has to state its own.

## 3. Equal solidity: whoever walked into the other stops

The player and the basic zombie are both 2. "Equal means nobody moves" would leave a zombie standing inside the player, and "split it in half" would let a basic zombie slowly shove the player back at half its own speed. Neither is wanted: only the brute pushes the player.

So ties are settled by **who walked into whom**. Each frame the player and each zombie remember how far they moved (`stepX`, `stepZ`: the player in `_movePlayer`, a zombie in `chase`). For two equally solid things, with `n` the unit vector from the second toward the first:

- the first's approach is how much of its step points against `n`;
- the second's approach is how much of its step points along `n`;
- the correction is shared in proportion to those approaches.

| Case | Result |
| --- | --- |
| Basic zombie walks into the standing player | The zombie takes all of the correction: it stops at the player's edge. |
| The player walks into a standing basic zombie | The player takes all of it: they are blocked. |
| Both walk into each other | They share it, the faster walker pushed back further. |
| Neither moved (for example, spawned overlapping) | Half each. |

Things that never walk (walls) report a step of 0.

## 4. The order of the rules

`Collisions.rules` is a list of layer pairs, run in order:

1. bullet, wall: a bullet is stopped before it reaches a zombie behind the wall.
2. player, wall
3. zombie, wall
4. bullet, zombie: before zombies hit the player, so a zombie shot this tick cannot also hurt the player.
5. zombie, player: the damage and the push described above.
6. zombie, wall (again): pushing a zombie out of the player may have moved it into a wall.
7. player, wall (again): the same for the player, who a brute may have shoved.

Each pair runs `onHit` on both sides, then recomputes the overlap (an earlier push may have changed it) and pushes whoever is less solid.

## 5. The player has a heading

A soldier holding a rifle has to face somewhere. `Player.heading` works like `Zombie.heading` (0 looks along +Z):

- walking sets it to the walking direction;
- shooting sets it toward the target, even between shots (the 0.25 s cooldown), and wins over the walking direction while the trigger is held;
- standing still keeps the last heading.

`syncPlayerNode` applies it as the node's rotation.

## 6. The models

All three zombie types and the player are models now, so the capsule fallback and the color map were removed from `scene_factory.dart`.

| Model | File | Look | Scale |
| --- | --- | --- | --- |
| Player | `player.glb` | Soldier: helmet and visor, vest with pouches, rifle held in both hands, blue armband | 1.2 |
| Basic | `zombie.glb` | as before | 1.2 |
| Fast | `fast.glb` | Small: about 1 m, big square head with spiky hair and glowing eyes, ragged orange shirt, a quick 16-frame walk | 1.15 |
| Brute | `brute.glb` | Bigger than before | 1.8 (was 1.5) |

The fast zombie's collision radius is 0.3 (was 0.4) and the brute's is 0.95 (was 0.8, height 1.9), so the collision circles match the new sizes. Each `.blend` source is next to its `.glb` in `tools/models/`.

### The player's animation runs only while moving

The soldier's arms and rifle are fixed to the body; only the legs swing. Unlike a zombie, which always walks, the player stands still when the player does. The clips are created paused, and each frame `_animatePlayer` plays them if the player's position changed since the last frame and pauses them otherwise.

### Playing every animation in a model

Blender exported the walk as five separate animations (`arm_lAction`, `leg_rAction`, and so on), one per part, not a single one. The first version of `_playWalk` played only the first, so only the left arm moved in the game while all parts moved in Blender. `_walkClips` now creates a clip for every animation in the file, all starting at the same point of the cycle so the parts stay in step. A file with a single animation works the same.

## Tests

- `collisions_test.dart`: `separate` (halves, apart stays put, a crowd), fast zombie pushed out, brute pushes the player, the four tie cases, no wall overlap after a push.
- `simulation_test.dart`: a basic zombie reaches the player without moving them, a brute pushes the player back, a brute blocks walking through it, zombies do not pile up, player heading.
- `hittable_test.dart`: the solidity ranking.
- `entity_nodes_test.dart`: the player node turns to its heading.

## Not verified

Nothing here was seen running in the game, only in unit tests and Blender renders. Unchecked: how the three models look and scale next to each other, whether the soldier faces the right way (it uses the same half-turn as the zombies), whether the leg swing matches the 8 units/s walk, jitter when the player is pinned between a basic zombie and a wall, and how a very large crowd behaves with 12 separation passes (each pass compares every pair).
