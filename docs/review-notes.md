# Review notes

Findings from the final review of branch `feat/flutter-scene-zombie-shooter`, and what happened to each. Six reviewers ran on the whole branch against `main`: vgv, architecture, test quality, code simplicity, PR readiness, and the Flutter companion reviewer. Every quoted line was checked against the code before it was counted. There were 0 critical findings, 13 important and 14 suggestions.

Fixes landed in commit `9a256a0`.

## Important

| ID | Finding | Location | Status |
| --- | --- | --- | --- |
| 01 | Share one camera between aiming and rendering | `game_view.dart` | Applied: `GameView` builds the camera and passes it through `SceneBindings.camera` |
| 02 | Cap the spawn timer while spawning is blocked | `spawner.dart` | Applied, with a test for the burst after the cap lifts |
| 03 | Dispose the scene when loading fails | `scene_factory.dart` | Applied. The file is excluded from coverage (needs a GPU), so this is not tested |
| 04 | Move input arbitration out of the widget state | `game_view.dart` | Applied: new pure-Dart `InputResolver` with unit tests |
| 05 | Test the mouse release the pause test name promises | `game_view_test.dart` | Applied |
| 06 | Cover auto-aim firing through `GameView` | `game_view_test.dart` | Applied, using a new `Simulation.addZombie` |
| 07 | Test `AppBlocObserver` and `bootstrap` | `lib/bootstrap.dart` | Applied. Template file this branch did not write, and the 100% gate could not see it before |
| 08 | Unverified Linux GPU row in the README | `README.md` | Applied: row removed, README says Linux is untested |
| 09 | No way to pause without a keyboard | `game_view.dart` | Applied: `PauseButton` |
| 10 | Score and health changes are not announced | `hud.dart` | Applied: announces health on damage only |
| 11 | Scene has no semantics and no non-pointer controls | `game_view.dart` | Partly applied: the play area has a localized label that names the keyboard and tap-to-walk controls. There is still no on-screen movement control for switch access |
| 12 | Pause decision and per-frame state reads live in the widget | `game_view.dart` | Partly applied: `GameCubit.togglePause()` owns the toggle. `_onTick` still reads the status each frame on purpose, so bloc stays out of the frame loop |
| 13 | Widget tests drive a real `GameCubit` instead of `MockCubit` | `game_view_test.dart` | **Deferred.** Those tests check the real wiring from simulation events to the cubit; a mock would remove that. The rendering-only tests could move to a mock |

## Suggestions

| ID | Finding | Location | Status |
| --- | --- | --- | --- |
| 14 | Replace the GPU error builder callback with the view itself | `game_view.dart:22` | Skipped |
| 15 | Collapse the four key sets into one key-to-axis map | `keyboard_input.dart` | Skipped |
| 16 | Use one tie-break rule for nearest-zombie searches | `aiming.dart`, `simulation.dart` | Skipped |
| 17 | Drop the `Spawner.arenaSize` parameter | `spawner.dart` | Skipped |
| 18 | Explain the `avoid_redundant_argument_values` suppression | `scene_factory.dart` | Applied |
| 19 | Avoid per-frame set and list allocation in `EntityNodes.sync` | `entity_nodes.dart` | Skipped |
| 20 | Take overlay colors from the theme | `pause_view.dart`, `hud.dart` | Skipped |
| 21 | A tap-to-walk also fires auto-aim shots | `game_view.dart` | Skipped. Documented in `docs/walkthrough/phase-8-pause-accessibility-and-docs.md` |
| 22 | Guard `start` and `toMenu` against a closed cubit; extract `_isPaused` | `game_cubit.dart` | Applied |
| 23 | `GameState` imports `Player` for `maxHealth` | `game_state.dart` | Skipped |
| 24 | Replace "this commit" in the README milestone table | `README.md` | Applied |
| 25 | Weak assertions (`isNotNull`, `lessThan(0)`) | `spawner_test.dart`, `simulation_test.dart` | Partly applied: one spawner check and the negative-movement check were strengthened. Other `isNotNull` checks remain (`aiming_test.dart`, one in `spawner_test.dart`) |
| 26 | Release held keys in `addTearDown` | `game_view_test.dart` | Skipped |
| 27 | Minor test and style items from the Flutter reviewer | various | Skipped: top-level `setUp` in two test files, bare `pumpWidget` in `app_test.dart`, hard-coded overlay colors, stick circles not excluded from semantics. The reviewer also said the `TextButton`s miss 48 dp; the tap-target guideline tests pass, so I did not act on it |

## Not covered by the review

- The Flutter reviewer did not review `lib/game/simulation/`, the 3D rendering files (`scene_factory.dart`, `entity_nodes.dart`, `arena.dart`), `lib/l10n/` or the native platform folders.
- The test-quality reviewer wrote no report file, and the Flutter reviewer's reply was not saved, so those two exist only as the lists above.
- Nothing was run by hand: no macOS, web or touch play-through, and no VoiceOver or TalkBack session.
