# Phase 7: game loop and HUD (milestone 6a)

Goal: turn the sandbox into a game you can start, lose and restart, with a score and health on screen.

## 1. The two worlds and the bridge between them

- **Per-frame world** (simulation + scene): positions, bullets, zombies. Changes every frame, lives in `GameView`.
- **Coarse world** (`GameCubit`): which screen, score, health. Changes a few times a second at most.

The bridge is the simulation's `onEvent` callback. `GameView.initState` creates the `Simulation` and maps each event to a cubit method:

| Event | Cubit method | Effect |
| --- | --- | --- |
| `ZombieKilled(points)` | `zombieKilled` | score += points |
| `PlayerHit(remaining)` | `playerHit` | health = remaining |
| `PlayerDied` | `playerDied` | status = gameOver |

The cubit never sees a position, so bloc never runs at 60 fps. The Phase 4 principle holds: bloc for coarse UI state, the engine's tick for per-frame data.

## 2. What was created

- **`GameState`**: `status`, `score`, `health` (Equatable) and `copyWith`.
- **`GameCubit`**: `start()` (also the restart), `toMenu()`, `zombieKilled`, `playerHit`, `playerDied`.
  - Events outside a run (menu, after game over) or after `close` are ignored, so nothing emits when it should not.
  - Cubits skip emits equal to the current state, so a repeated `playerHit(90)` or a second `playerDied()` emits nothing: game over fires once.
- **`GamePage`** chooses the screen by `status`: menu, `GameView` (playing or paused), game over.
- **Restart without a reset method:** leaving `playing` removes `GameView` from the tree and entering it builds a new one, so every run gets a fresh `Simulation`, clock, input state and scene. Nothing has to be cleared by hand, and dispose releases the old one.
- **`MenuView`, `GameOverView`**: buttons with `autofocus`, so Enter or Space works without a mouse.
- **`Hud`**: score and health over the scene, on a dark translucent backing for contrast, wrapped in `IgnorePointer` so touches still reach the joystick and mouse input below. It reads the cubit with `context.select`, so it rebuilds only when its own value changes.
- **Localization**: en and es strings, with `{score}` and `{health}` int placeholders. `l10n.yaml` now has `required-resource-attributes: true` (each string needs a description) and `untranslated-messages-file`.

## 3. Why these choices

- **Callback to cubit methods, not a stream**: synchronous, nothing to subscribe to or cancel.
- **Rebuild the view to restart** instead of `simulation.reset()`: a reset must remember every field; a new object cannot forget one.
- **`paused` already exists** in the enum and maps to the game view; Phase 8 adds how to enter it.

## 4. A plan correction

The plan's check `test ! -s untranslated_messages.json` can never pass: with nothing untranslated, Flutter writes the two bytes `{}`. The check is now `grep -qx '{}' untranslated_messages.json`, and the generated file is gitignored.

## 5. Verified / not verified

- Analyzer clean, 150 tests pass, coverage 100%. `blocTest` covers the cubit, `MockCubit` covers every screen, and `GamePage` tests cover menu, play, death and restart (a new `GameView` state each run).
- **Not run by hand**: no play-through to death on macOS or web, so the HUD look and the real 3D scene after restart are unchecked.
