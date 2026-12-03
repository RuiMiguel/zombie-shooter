# Phase 11: lights and materials

A lighting pass over the scene. Nothing in the simulation changed.

## Lights

- **Sun** (`buildArenaLight`, `arena.dart`): the `DirectionalLight` is now a warm white and has `castsShadow: true`, so walls, zombies and the player throw shadows on the ground. `shadowMaxDistance: 60` covers the arena from the camera.
- **Player light** (`buildPlayerLight`): a cool-blue `PointLight` with a 9-unit range. It is attached to the player node as a `PointLightComponent`, so the engine moves it with the node and no per-frame code is needed. This is the first `Component` the game uses.

## Scene settings (`_setAtmosphere`, `scene_factory.dart`)

- `environmentIntensity = 0.5`: the default studio environment is the ambient term. Halving it darkens the shadowed sides so the sun and the player light matter.
- `toneMapping = ToneMappingMode.aces`: a filmic curve for bright spots.
- `fog`: a thin, dark exponential fog (density 0.012) so the arena edges fade out.

## Materials

`_lit` now takes a `roughness` and an optional `emissive` color:

| Surface | Roughness | Notes |
| --- | --- | --- |
| Ground | 0.95 | matte |
| Walls | 0.9 | matte |
| Player | 0.35 | glossier, picks up the sun highlight |
| Zombies | 0.75 | faint emissive glow (15% of the body color) so they stay readable in the dark |

## Not verified

The values are guesses. The web build compiles, and the unit tests cover the two light builders, but I did not look at the rendered result. Shadows, fog density and the emissive glow need a visual check and tuning; `scene_factory.dart` is excluded from coverage because it needs a GPU.
