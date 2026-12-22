# Phase 17: a zombie HUD, a joypad and manual aiming

On a phone the game left wide empty bands above and below the arena, and it chose the targets for you. This phase fills the bands with a HUD and a joypad, gives the screens a horror look and hands aiming to the player.

None of it touches flutter_scene: it is all Flutter widgets around the `SceneView`, plus one rule removed from the simulation.

## 1. One dark theme

`zombie_style.dart` holds the colors (`ZombieColors`: dried blood, rot, old bone) and `buildZombieTheme()`, a dark Material 3 theme seeded with the blood red. `App` uses it, so the menu, pause and game-over screens change too. The dark `scaffoldBackgroundColor` is also what shows around the arena.

## 2. A health bar instead of a number

`HealthBar` (`health_bar.dart`) is a `CustomPaint`:

- A dark track, filled with a red gradient as wide as `health / maxHealth`.
- A torn right edge and a few drips, which disappear as the blood drains past them.
- At 30% or less the blood turns bright.

A `TweenAnimationBuilder` drains it over 350 ms, or at once when the system asks for no animations. A bar says nothing to a screen reader, so it carries a `Semantics` label with the number ("Health: 70"), and the HUD still announces damage.

## 3. The frame rate is not part of the HUD

`FpsOverlay` is a small label halfway down the right edge of the arena. It is a debugging aid: apart from the HUD, ignored by touches and left out of what a screen reader reads.

## 4. Two layouts

`GameView` decides from two things:

| | Tall screen | Wide screen |
| --- | --- | --- |
| Phone or tablet | HUD, arena and joypad stacked in a `Column` | arena full screen, HUD and joypad drawn over it |
| Computer | arena full screen, HUD drawn over it, no joypad | the same |

"Phone or tablet" is `defaultTargetPlatform` being Android or iOS, which on the web is the platform of the browser. `GameView.touchControls` overrides it, which is how the tests reach both.

Turning a phone moves the scene to another place in the widget tree. Without care, Flutter would dispose its state and load the models again, so the arena sits in a `KeyedSubtree` with a `GlobalKey` and is moved instead. The camera fits whatever size the arena gets (`fitArenaCamera`), as before.

## 5. The joypad

`joypad.dart` has two controls that listen to raw pointers, so both can be held at once:

- **`PadStick`** stays in place. It reuses `StickMovement`, with the stick's center as the origin.
- **`ShootButton`** fires while held. It measures the drag from where the finger landed, with its own `StickMovement`, and passes it to a `Trigger`.

`Trigger` (`lib/game/input/trigger.dart`) keeps what the game reads once per frame:

- A press shorter than one frame still fires once.
- A drag shorter than the dead zone (a quarter of the way) sets no direction.
- The direction survives the release until the next press, so a quick flick is not lost.

Pausing releases both, because the finger-up may never arrive.

On a phone the arena itself only takes a tap, to walk there.

## 6. Aiming by hand

Auto-aim is gone, with `nearestTarget` and `InputSnapshot.autoAim`. A shot now needs only two fields:

- `firing`: shoot.
- `aim`: a point on the ground, or null to shoot the way the player faces.

`InputResolver` fills `aim` from whichever device is shooting: the mouse gives the point under the pointer, and the shoot button gives a direction, turned into a point one step from the player. The simulation turns the player toward it, so you can walk one way and shoot another.

The first shot leaves as soon as the button is pressed, before any drag: it goes the way the player faces.

This changes what earlier phases describe: a touch no longer fires at the nearest zombie.

## Tests

- `health_bar_test.dart`: paints at every level, drains over time or at once, and reads the number to a screen reader.
- `trigger_test.dart`: held, a short press, the dead zone and a flick.
- `input_resolver_test.dart` and `simulation_test.dart`: the drag becomes a point, and a shot with no point goes forward.
- `game_view_test.dart`: both layouts, each control, both at once, pausing and tapping to walk.
- `accessibility_test.dart`: the joypad and HUD meet the tap target and label guidelines.

## Not verified

The layout was checked in a phone-sized browser and the aiming on one Android phone. Not checked: iOS, tablets, very short screens, a screen reader on a real device, and whether the drips and colors read well in daylight.
