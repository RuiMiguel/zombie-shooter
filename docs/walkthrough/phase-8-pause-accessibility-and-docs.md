# Phase 8: pause, accessibility and docs (milestone 6b)

Goal: make the game safe to leave and use for everyone: pause, screen readers, keyboard-only play, and touch without dragging.

## 1. Pause

- **`GameCubit.pause()` / `resume()`**: only valid from `playing` / `paused`. Events are ignored while paused.
- **Triggers**: Esc or P (`CallbackShortcuts`) and `AppLifecycleListener.onInactive`, which fires on Alt-Tab, another browser tab, or the home button. Pausing also releases a held mouse button, because a button-up outside the window is never reported.
- **Stopping**: `_onTick` returns early while paused, so the simulation does not step. The scene still draws, so the world is frozen on screen.
- **No zombie burst on resume**: the first frame after a pause reports the whole pause as its delta. `FrameClock.markResumed()` drops that frame, and anything longer is clamped to 0.1 s anyway. Tested.
- **`PauseView`** sits in a `Stack` *outside* the input widgets, so pressing Resume is never read as a shot, a stick or a tap-to-walk.
- **Focus**: `GameView` owns a `FocusNode` for keyboard input and takes focus back on resume, because the Resume button held it.

## 2. Tap to walk (touch)

Dragging a stick is hard for some people, so a quick tap on the ground also works.

- `VirtualStick` reports a tap when a touch ends without dragging past `kTouchSlop` and before `kLongPressTimeout` (a `Timer`, so it is testable).
- `GameView` turns the tap into a ground point with the same unprojection as aiming and passes it as `InputSnapshot.walkTo`.
- The simulation walks toward it at player speed and slows on the last step to stop exactly on the point. Keys or the stick cancel it.
- Known quirk: a touch is also "firing" while down, so a tap fires one auto-aimed shot if a zombie is in range.

## 3. Accessibility

- **HUD**: `MergeSemantics` makes score and health one node, read together. White text on a 54% black backing for contrast over any scene.
- **Game over**: the title is a header and a **live region**, so a screen reader announces it when it appears.
- **Pause title**: a header.
- **Keyboard**: menu, game-over and pause screens autofocus their primary button, so Enter or Space works with no pointer.
- **Tap targets**: tested with `androidTapTargetGuideline`, `iOSTapTargetGuideline` and `labeledTapTargetGuideline` on all three screens.
- **Text scale 2.0**: tested on all screens and the HUD with no overflow (the screens scroll).

## 4. Disposal checklist

| Resource | Released by | Test |
| --- | --- | --- |
| `AppLifecycleListener` | `GameView.dispose` | after removing the view, going inactive does not pause |
| Game `FocusNode` | `GameView.dispose` | after removing the view, Esc does not pause |
| Key handling | `Focus` and `CallbackShortcuts` leave the tree | same test |
| Stick long-press `Timer` | cancelled on release and `dispose` | long-press and cancel tests |
| Simulation to cubit link | a plain callback, nothing to cancel; the cubit ignores events once closed | cubit test |
| Scene and nodes | `scene.dispose()` in `scene_factory.dart`; node lists are rebuilt with each new `GameView` | **not automated** (needs a GPU) |

Restart builds a fresh `GameView`, so the old simulation, clock and input state are simply discarded.

## 5. Testing note

A change made directly on a cubit reaches a `context.select` one frame after the pump that sees it, so the tests pump twice. Through real input the delay is invisible.

## 6. Verified / not verified

- Analyzer clean, 185 tests pass, coverage 100%.
- **Not run by hand**: no VoiceOver or TalkBack session, no real touch device, no macOS play session. Semantics are asserted in widget tests only.
