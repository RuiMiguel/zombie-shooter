# Phase 9: the `Hittable` mixin and walls

Goal: make "what happens when two things touch" a behaviour a thing *has*, so a new kind of thing (a wall) needs no new `Simulation` method.

## 1. The idea

Before, `Simulation` knew every pair: `_hitZombies` for bullets and zombies, `_hurtPlayer` for zombies and the player. Adding a wall would have meant a third method and more `if`s.

Now each thing mixes in `Hittable` (`lib/game/simulation/hittable.dart`) and answers four questions about itself:

| Member | Meaning |
| --- | --- |
| `layer` | its kind: `player`, `zombie`, `projectile`, `wall` |
| `hitRadius`, `x`, `z` | its circle (walls are boxes, see below) |
| `hitDamage` | health it takes from what it hits (zombie contact is 10, a bullet is 1, a wall is 0) |
| `onHit(other)` | what a hit does to *it* |
| `isActive`, `hitsOnce`, `blocksMovement` (replaced by `solidity` in phase 13), `pushOut` | small switches with sensible defaults |

What "being hit" means is decided by the thing hit:

- **Zombie**: `health -= other.hitDamage`. At 0 it is no longer active; the simulation removes it and reports `ZombieKilled`.
- **Projectile**: any hit uses it up (`isSpent`).
- **Player**: loses `other.hitDamage` once per 0.5 s window (invulnerability moved into `Player`), whatever touches at once.
- **Wall**: nothing. It never loses anything.

## 2. Who decides which pairs collide

`Collisions` (`collisions.dart`) holds the rules as data, in order:

```
projectile vs wall -> player vs wall -> zombie vs wall -> projectile vs zombie -> zombie vs player
```

- Walls come first, so a bullet is stopped before it reaches a zombie behind the wall, and characters are pushed out of walls before anything else reads their position.
- Bullets vs zombies run before zombies vs player. A zombie that just died is no longer `isActive`, so it cannot hurt the player the same tick. That was the "kills before damage" rule; it now falls out of the order and `isActive`, with no special code.
- `hitsOnce` (bullets) means each bullet hits only the deepest overlap per rule: the nearest zombie, the nearest wall.
- A new kind of thing needs a layer and, if it should hit something new, one line in the rule list.

The simulation turns state changes into events afterwards: dead zombies become `ZombieKilled`, a drop in the player's health becomes `PlayerHit` and, at 0, `PlayerDied`. The things themselves never emit events.

## 3. Overlap math

`overlapOf(a, b)` returns how deep two things overlap and the direction to push `a` out:

- **Circle and circle**: compare the distance between centers with the radii.
- **Circle and wall (a box)**: find the point of the box nearest the circle's center (clamp the center into the box) and measure from there. This covers faces and corners. A center inside the box leaves by the nearest face.
- **Wall and wall**: never collide.

Walls are boxes (`halfWidth`, `halfDepth`), so the player slides along a wall face instead of snagging on an invisible circle.

## 4. In the scene

Walls never move, so `scene_factory.dart` builds one `CuboidGeometry` node per wall once, from `simulation.walls`, and positions it with `syncWallNode`. They are 2 units tall, above the bullets' 1.0 flight height, so a wall visibly stops a shot. `arenaWalls` in `simulation.dart` is the layout; the player's start at the center stays clear (tested).

## 5. What did not change

Every existing simulation test passes unchanged: the same rules, expressed through `Hittable`. This is a refactor plus walls, not new gameplay rules.

## 6. Limits to know about

- **Zombies have no pathfinding.** A zombie directly behind a wall pushes against it and stays there until the player moves. Fine for a sample, a real game would add steering.
- **Auto-aim ignores walls.** It targets the nearest zombie even if a wall is in the way; the shot hits the wall.
- **Only the simulation knows walls.** Rendering them is not covered by tests (`scene_factory.dart` needs a GPU).

## 7. Verified / not verified

- Analyzer clean, 239 tests pass, coverage 100%.
- **Not run by hand**: no play session, so how the walls look and feel in the arena is unchecked.
