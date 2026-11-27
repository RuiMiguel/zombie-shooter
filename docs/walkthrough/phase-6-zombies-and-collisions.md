# Phase 6: zombies, spawning and collisions (milestone 5)

Goal: enemies that chase the player, a spawner that feeds them in, collisions between bullets, zombies and the player, and events that report what happened. This phase adds almost no new flutter_scene API: it shows that **adding more things to the scene is just more of the same node pattern**.

## 1. flutter_scene: what is new (and what is not)

Nothing new in the engine. A zombie is a `Node` holding a `Mesh` (`CapsuleGeometry` plus a lit material), exactly like the player. The two ideas this phase reinforces:

- **One shared mesh, one node per entity.** Geometry and materials allocate GPU buffers. Up to 50 zombies share a single red capsule `Mesh`; each gets only its own `Node` (a cheap transform). Same trick as bullets in Phase 5.
- **The scene is a picture of the simulation.** Collisions are decided in plain Dart on 2D circles. The engine never knows a zombie died; the zombie simply disappears from `simulation.zombies`, and next frame `ZombieNodes.sync` removes its node.

## 2. What was created

### Simulation (pure Dart, no Flutter or engine imports)

- **`Zombie`**: mutable `x`, `z`; `speed = 3` (slower than the player's 8), `radius = 0.5`, `points = 10`. `chase(targetX, targetZ, dt)` moves at most `speed * dt` toward the target and stops on it, so it never overshoots or divides by zero.
- **`Spawner`**: `update(dt, playerX:, playerZ:, alive:)` returns a new `Zombie` once per `interval` (1 s), or null.
  - Picks a random point on the **edge ring** of the arena. Up to 10 tries to find one at least `minPlayerDistance = 8` from the player; if none, it returns null and stays "due", so it tries again next step instead of waiting another interval.
  - Nothing spawns at `maxZombies = 50`.
  - The `Random` is injected, so tests seed it and get repeatable positions.
- **`SimulationEvent`** (sealed): `ZombieKilled(points)`, `PlayerHit(remainingHealth)`, `PlayerDied`. The simulation reports through an `onEvent` callback and never touches the UI. Phase 7's cubit will listen.
- **`Player.health`** (`maxHealth = 100`).
- **`Simulation`** gained zombies, an optional spawner, `onEvent`, `isOver`, and this step order:
  1. If the player is dead, do nothing.
  2. Tick down invulnerability, move the player, advance bullets, fire.
  3. Move zombies toward the player, then spawn.
  4. **Bullets vs zombies** (kills first).
  5. **Zombies vs player** (damage second).

### Rules that are easy to get wrong

- **A bullet kills at most one zombie**: the nearest one it overlaps, and the bullet is consumed.
- **Kills before damage**: a zombie shot this tick cannot also hurt the player in the same tick.
- **One hit per invulnerability window** (0.5 s, 10 damage): two zombies touching at once cost 10 HP, not 20.
- **`PlayerDied` fires exactly once** (after the last `PlayerHit`), and `step` is then a no-op.
- **Auto-aim now targets real zombies.** The old callback seam was replaced by the zombie list itself.

### View

- **`EntityNodes<T>`** replaces the projectile-only node list: it takes `create`, `onAdd`, `onRemove` and `place`. `ProjectileNodes` and `ZombieNodes` are typedefs of it. Plain `Node()`s test it with no GPU.
- **`syncZombieNode`** stands a zombie capsule on the ground.
- **`scene_factory.dart`** builds the shared zombie mesh and syncs `ZombieNodes` each tick. **`GameView`** now gives the simulation a `Spawner`.

## 3. Why these choices

- **Circle collisions** (distance versus sum of radii): cheap, rotation-free, and exact enough for capsules seen from above. Squared distances avoid a `sqrt` per pair.
- **Brute force** (every bullet against every zombie): at most a few dozen of each, so a spatial grid would be complexity with no payoff.
- **Spawn on the edge, away from the player**: zombies visibly walk in, and nobody spawns on top of you.
- **Events through a callback**, not a stream: synchronous, no subscription to leak, trivial to test.
- **Stepping clamped to 0.1 s** (`FrameClock`) also keeps a fast bullet from tunneling through a zombie between frames: it moves 2 units per step against a 0.65 reach.

## 4. What was verified

- Analyzer clean. 131 tests pass. Coverage is 100% (with `scene_factory.dart` excluded).
- The simulation folder still imports no Flutter, flutter_scene or `dart:ui`.

## 5. Not verified

- **No manual play this phase.** The web build compiled, but I could not serve it to the in-app browser here (starting a local server was blocked, and the preview tool looks for its config in another folder). The rendering of zombie capsules and the 60-second macOS play required by the plan's validation have **not** been done.
- Zombie colour and size from 30 units up are untuned.
