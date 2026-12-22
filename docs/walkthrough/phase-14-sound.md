# Phase 14: sound

Sounds for a shot, for things being hit (a bullet in a zombie, a bullet on a wall, a zombie biting the player) and for background music. The simulation stays silent. It only reports that something happened, as it already does for kills and hits, and the view decides what to play.

## 1. The sounds are made, not downloaded

`tools/audio/make_sounds.py` synthesizes all three with nothing but Python's standard library, so there are no samples to license and no files to find. Run it again after changing any number:

```bash
python3 tools/audio/make_sounds.py
```

It writes mono 16-bit 22.05 kHz WAV files to `assets/audio/`:

| File | Length | What it is |
| --- | --- | --- |
| `shoot.wav` | 0.22 s | A noise crack with a falling low thump |
| `hurt.wav` | 0.45 s | The player bitten: two quick chomps of crunchy noise over a buzzy, falling growl |
| `hit_zombie.wav` | 0.20 s | A bullet in a zombie: a short, wet thud |
| `hit_wall.wav` | 0.30 s | A bullet on a wall: a metallic ping that drops as it rings |
| `music.wav` | 16 s | A loop in A minor: a pad that swells on each chord (Am, Am, F, G, Am, E), a bass pulse, a heartbeat on beats 1 and 3, and a few cold bell notes. Notes that run past the end wrap to the start, so the loop has no click |

**Update:** the script was later deleted from the repo, like the Blender scripts. The `.wav` files in `assets/audio/` are what the game uses, and any editor can replace them. The script is still in the git history (`git show bcde011:tools/audio/make_sounds.py`) if you want to regenerate them.

The script also keeps each file under its loudness limit (no clipping). Making music with code is crude: if you want something nicer, drop in your own `music.wav` with the same name and nothing else has to change.

The files are plain assets, so `pubspec.yaml` lists `assets/audio/`. (The 3D models are different: they go through the build hook. See phase 12.)

## 2. Sounds in the `Hittable` mixin

A hit is already something a thing answers for itself (`onHit`), so what a hit *sounds like* is too. `Hittable` has one more member:

```dart
HitSound? soundWhenHitBy(Hittable other) => null;
```

`HitSound` is an enum in `hittable.dart` (`zombieHit`, `wallHit`, `playerHurt`). It only names the sound; which file plays is the view's business, so the simulation stays free of audio. The default is silence, and each thing answers for itself:

| Thing | Sounds when hit by | Sound |
| --- | --- | --- |
| Zombie | anything that does damage (`hitDamage > 0`), so a bullet and not the player's touch | `zombieHit` |
| Wall | anything that is used up on it (`hitsOnce`), so a bullet and not a zombie leaning on it | `wallHit` |
| Player | anything that does damage, but only while it can be hurt | `playerHurt` |
| Bullet | nothing | none |

The player's rule matters. Zombies touch the player every frame, but the player can only be hurt once per 0.5 s. Collisions asks `soundWhenHitBy` just *before* calling `onHit`, so the player answers from the state it is in when hit: the first bite sounds and the rest, while it is invulnerable, stay silent. The sound and the damage always agree.

`Collisions.resolve` takes an optional `onSound` callback and calls it with each sound, in order. `Simulation` turns each into an event:

```dart
final class Impact extends SimulationEvent { final HitSound sound; }
```

Adding a sound for a new kind of thing is one `soundWhenHitBy` override and one enum value; no rule and no `Simulation` code changes. Shooting is not a hit, so it keeps its own event:

```dart
final class ShotFired extends SimulationEvent { ... }
```

`Simulation._fire` reports it when a projectile is created, not during the cooldown and not when there is no target. The game cubit cares about neither event, so only the view reads them. `PlayerHit` is unchanged: it still carries the health to the cubit, and no longer has anything to do with sound.

## 3. `GameAudio`: what the game asks for

`lib/game/audio/game_audio.dart` is an interface with six calls: `shoot`, `hit(HitSound)`, `startMusic`, `pauseMusic`, `resumeMusic`, `stopMusic`. Two classes implement it:

- `SilentAudio`: does nothing. It is the default everywhere, so tests and any code that does not care never need a sound device.
- `AudioPlayersGameAudio` (`audioplayers_game_audio.dart`): plays the files with the [`audioplayers`](https://pub.dev/packages/audioplayers) package. It is excluded from coverage, like `scene_factory.dart`, because it needs a platform audio engine.

The same trick as `sceneBuilder`: the real one is passed in from `main_*.dart`, and `App`, `GamePage` and `GameView` each take an `audio` parameter that defaults to silent.

```dart
await bootstrap(() => App(audio: AudioPlayersGameAudio()));
```

### How the real one plays

- One player per sound (the shot, and one for each `HitSound`), so a bite never cuts off a bullet hit. The effects use `PlayerMode.lowLatency`, so they sound the moment they happen. The music player is set to loop.
- Volumes: shot 0.5, hits 0.9, music 0.35, so the music sits behind the effects.
- The players are created on first use, not when the app starts, because creating one talks to the platform and the app may not be ready yet.
- A failure never reaches the game: no audio device, or a browser that blocks sound until the first tap, only logs a line. The calls are fire and forget.

On the web a browser blocks sound until the user has tapped or clicked something. The music starts when a run starts, which is right after the player presses Start, so it counts.

### Two things that only showed on an Android phone

The tests and the build passed, and both of these were still broken:

- **A shot silenced the music.** By default every player asks Android for the *audio focus* when it starts, and Android stops whoever had it. All players now use `AudioContextConfigFocus.mixWithOthers`, so none takes it from another.
- **Effects stopped sounding.** A `lowLatency` player is backed by Android's `SoundPool`, which never reports that a sound ended. Playing again only "resumed" the finished sound. Each effect is now stopped, then played, with `ReleaseMode.stop` so the sound stays loaded in between.

A smaller one came out of profiling: by default every playing player asks the platform for its position on every frame. Nothing here shows a position, so `positionUpdater` is set to null.

## 4. Where the view calls it

All in `game_view.dart`:

| When | Call |
| --- | --- |
| The view is created (a run starts) | `startMusic()` |
| `ShotFired` | `shoot()` |
| `Impact(sound)` | `hit(sound)` |
| Status changes to paused | `pauseMusic()` |
| Status changes back to playing | `resumeMusic()`, then the existing "first frame back" fix |
| The view is removed (game over, back to the menu) | `stopMusic()` |

`GameView` only exists while the run is playing or paused, so the music's life follows it: restarting after game over builds a new view and the music starts from the beginning.

## Tests

- `hittable_test.dart`: what each thing answers from `soundWhenHitBy`, including the player going silent while invulnerable.
- `collisions_test.dart`: a bullet in a zombie, a bullet on a wall, one bite not two, and silence for leaning on a wall or touching a zombie.
- `simulation_test.dart`: `ShotFired` once per shot (none during the cooldown), `Impact` for a kill and a bite. Older tests that assumed the only events were kills and hits now look for the event they mean.
- `game_view_test.dart`, with a `RecordingAudio` fake in `test/helpers/`: music starts with the view and stops when it leaves, pause and resume, a shot plays the shot, an impact plays the sound it names.
- `game_audio_test.dart`: `SilentAudio` accepts every call.

## Not verified

Shots and music were checked by ear on one Android phone. Not checked: the two hit sounds on their own, whether the music is pleasant for more than a minute, the volume balance, macOS and iOS, latency of the shot on the web, and whether the browser's autoplay rule lets the music start.
