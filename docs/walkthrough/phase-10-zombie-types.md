# Phase 10: zombie types

Three kinds of zombie, with no new classes: a zombie is the same `Zombie` with different numbers.

## The data: `ZombieType`

`lib/game/simulation/zombie.dart` holds an enum. Each value carries its health, speed, radius, capsule height, points, contact damage and spawn weight.

| Type | Health | Speed | Radius | Points | Contact damage | Spawn weight |
| --- | --- | --- | --- | --- | --- | --- |
| basic | 1 | 3 | 0.5 | 10 | 10 | 6 |
| fast | 1 | 6 | 0.4 | 20 | 10 | 3 |
| brute | 5 | 2 | 0.8 | 50 | 25 | 1 |

A new kind is one more enum entry plus a color in `scene_factory.dart`. The numbers are first guesses; tune them by playing.

## What changed

- `Zombie` takes a `type` (default `basic`). Health, `hitRadius`, `hitDamage` and chase speed all read from it. The old `Zombie.speed`, `Zombie.radius` and similar statics are gone.
- `Spawner` picks a type after it picks a position, weighted by `spawnWeight`, using the injected `Random`, so a seeded spawner stays repeatable.
- `Simulation` emits `ZombieKilled(zombie.type.points)`, so a brute is worth more.
- `EntityNodes.create` now receives the entity (`Node Function(T entity)`), so each zombie gets a node with the mesh for its type.
- `scene_factory.dart` builds one capsule mesh per type (red, orange, purple) and shares it between nodes of that type. `syncZombieNode` uses the type's size to stand the capsule on the ground.

## Not done

- No health indicator: a brute looks the same after four hits.
- Spawn weights are constant; nothing makes harder types more likely over time.
- The scene (`scene_factory.dart`) is not covered by tests and was not run by hand.
