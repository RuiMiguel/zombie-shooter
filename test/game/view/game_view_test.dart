import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/audio/game_audio.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/simulation/frame_clock.dart';
import 'package:zombie_shooter/game/simulation/hittable.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/simulation_event.dart';
import 'package:zombie_shooter/game/view/arena.dart';
import 'package:zombie_shooter/game/view/game_view.dart';
import 'package:zombie_shooter/game/view/gpu_unavailable_view.dart';
import 'package:zombie_shooter/game/view/health_bar.dart';
import 'package:zombie_shooter/game/view/hud.dart';
import 'package:zombie_shooter/game/view/joypad.dart';
import 'package:zombie_shooter/game/view/pause_view.dart';

import '../../helpers/helpers.dart';

void main() {
  group('GameView', () {
    late SceneBindings bindings;

    Future<void> pumpGame(
      WidgetTester tester, {
      GameAudio audio = const SilentAudio(),
    }) {
      return tester.pumpApp(
        GameView(
          audio: audio,
          touchControls: false,
          sceneBuilder: (context, b) {
            bindings = b;
            return const Text('fake scene');
          },
        ),
      );
    }

    testWidgets('labels the play area for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpGame(tester);
      expect(find.bySemanticsLabel(RegExp('^Game area')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the on-screen pause button pauses, with no keyboard', (
      tester,
    ) async {
      await pumpGame(tester);
      final cubit = tester.element(find.byType(GameView)).read<GameCubit>()
        ..start();
      await tester.pump();
      await tester.tap(find.byTooltip('Pause'));
      expect(cubit.state.status, GameStatus.paused);
    });

    testWidgets('shows the HUD over the scene', (tester) async {
      await pumpGame(tester);
      expect(find.text('Score: 0'), findsOneWidget);
      expect(
        tester.widget<HealthBar>(find.byType(HealthBar)).health,
        Player.maxHealth,
      );
    });

    group('phone screens', () {
      testWidgets('a portrait view raises the camera to show enough', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(360, 780)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpGame(tester);
        expect(bindings.camera.position.y, greaterThan(arenaCameraHeight));
      });

      testWidgets('a landscape view keeps the default camera height', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(1280, 720)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpGame(tester);
        expect(bindings.camera.position.y, arenaCameraHeight);
      });
    });

    group('frame rate overlay', () {
      testWidgets('is shown apart from the HUD and follows the frame rate', (
        tester,
      ) async {
        await pumpGame(tester);
        expect(find.text('0 fps'), findsOneWidget);
        for (var i = 0; i < 32; i++) {
          bindings.onTick(1 / 64);
        }
        await tester.pump();
        expect(find.text('64 fps'), findsOneWidget);
      });
    });

    group('sound', () {
      late RecordingAudio audio;

      setUp(() {
        audio = RecordingAudio();
      });

      testWidgets('music starts with the view and stops when it leaves', (
        tester,
      ) async {
        await pumpGame(tester, audio: audio);
        expect(audio.calls, ['startMusic']);
        await tester.pumpWidget(const SizedBox());
        expect(audio.calls, ['startMusic', 'stopMusic']);
      });

      testWidgets('pausing pauses the music and resuming continues it', (
        tester,
      ) async {
        await pumpGame(tester, audio: audio);
        final cubit = tester.element(find.byType(GameView)).read<GameCubit>()
          ..start()
          ..pause();
        await tester.pump();
        expect(audio.calls.last, 'pauseMusic');
        cubit.resume();
        await tester.pump();
        expect(audio.calls.last, 'resumeMusic');
      });

      testWidgets('a shot plays the shot sound', (tester) async {
        await pumpGame(tester, audio: audio);
        bindings.simulation.onEvent!(const ShotFired());
        expect(audio.calls, ['startMusic', 'shoot']);
      });

      testWidgets('an impact plays the sound it names', (tester) async {
        await pumpGame(tester, audio: audio);
        bindings.simulation.onEvent!(const Impact(HitSound.playerHurt));
        bindings.simulation.onEvent!(const Impact(HitSound.wallHit));
        expect(audio.calls, ['startMusic', 'hit:playerHurt', 'hit:wallHit']);
      });
    });

    testWidgets('forwards simulation events to the cubit', (tester) async {
      await pumpGame(tester);
      final cubit = tester.element(find.byType(GameView)).read<GameCubit>()
        ..start();
      final onEvent = bindings.simulation.onEvent!;

      onEvent(const ZombieKilled(10));
      onEvent(const PlayerHit(90));
      await tester.pump();
      expect(cubit.state.score, 10);
      expect(cubit.state.health, 90);
      expect(find.text('Score: 10'), findsOneWidget);

      onEvent(const PlayerDied());
      expect(cubit.state.status, GameStatus.gameOver);
    });

    group('pausing', () {
      late GameCubit cubit;

      // A cubit change reaches a `select` one frame after the build that
      // sees it, so direct calls need a second pump.
      Future<void> settle(WidgetTester tester) async {
        await tester.pump();
        await tester.pump();
      }

      Future<void> startGame(WidgetTester tester) async {
        await pumpGame(tester);
        cubit = tester.element(find.byType(GameView)).read<GameCubit>()
          ..start();
        await tester.pump();
      }

      testWidgets('Escape and P toggle pause', (tester) async {
        await startGame(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(cubit.state.status, GameStatus.paused);
        expect(find.byType(PauseView), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
        await tester.pump();
        expect(cubit.state.status, GameStatus.playing);
        expect(find.byType(PauseView), findsNothing);
      });

      testWidgets('losing the app pauses, and releases a held mouse button', (
        tester,
      ) async {
        await startGame(tester);
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.down(const Offset(600, 300));

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await settle(tester);
        expect(cubit.state.status, GameStatus.paused);

        // Back in the game, the button the window never saw released must not
        // keep firing.
        cubit.resume();
        await settle(tester);
        bindings
          ..onTick(0.1)
          ..onTick(0.1);
        expect(bindings.simulation.projectiles, isEmpty);
        await mouse.up();
      });

      testWidgets('a paused game does not step', (tester) async {
        await startGame(tester);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
        cubit.pause();
        await tester.pump();
        bindings.onTick(0.1);
        expect(bindings.simulation.player.x, 0);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
      });

      testWidgets('resume drops the first frame, then steps again', (
        tester,
      ) async {
        await startGame(tester);
        cubit.pause();
        await settle(tester);
        await tester.tap(find.text('Resume'));
        await tester.pump();
        expect(cubit.state.status, GameStatus.playing);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
        // The frame that spans the pause is discarded: no burst of movement.
        bindings.onTick(0.1);
        expect(bindings.simulation.player.x, 0);
        bindings.onTick(0.1);
        expect(bindings.simulation.player.x, closeTo(Player.speed * 0.1, 1e-9));
      });

      testWidgets('keyboard control returns after resuming', (tester) async {
        await startGame(tester);
        cubit.pause();
        await tester.pump();
        cubit.resume();
        await tester.pump();
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
        bindings
          ..onTick(0.1)
          ..onTick(0.1);
        expect(bindings.simulation.player.x, greaterThan(0));
      });

      testWidgets('the pause menu returns to the main menu', (tester) async {
        await startGame(tester);
        cubit.pause();
        await settle(tester);
        await tester.tap(find.text('Menu'));
        expect(cubit.state.status, GameStatus.menu);
      });

      testWidgets('releases its listeners when removed', (tester) async {
        final shared = GameCubit()..start();
        addTearDown(shared.close);
        await tester.pumpApp(
          GameView(sceneBuilder: (context, b) => const Text('scene')),
          gameCubit: shared,
        );
        await tester.pumpApp(const SizedBox(), gameCubit: shared);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(shared.state.status, GameStatus.playing);
      });
    });

    group('tap to walk', () {
      testWidgets('a tap walks toward that ground point', (tester) async {
        await pumpGame(tester);
        // Right of center is +X.
        await tester.tapAt(const Offset(600, 300));
        bindings.onTick(0.1);
        expect(bindings.simulation.player.x, greaterThan(0));
      });

      testWidgets('keeps walking, stops on arrival, and does not drift', (
        tester,
      ) async {
        await pumpGame(tester);
        await tester.tapAt(const Offset(600, 300));
        // Two seconds is plenty to arrive and too short for a spawned zombie
        // (8 units away or more, at 3 units per second) to reach the player.
        for (var i = 0; i < 20; i++) {
          bindings.onTick(0.1);
        }
        final arrived = bindings.simulation.player.x;
        bindings.onTick(0.1);
        expect(bindings.simulation.player.x, arrived);
        expect(arrived, greaterThan(1));
      });

      testWidgets('steering by key cancels the walk', (tester) async {
        await pumpGame(tester);
        await tester.tapAt(const Offset(600, 300));
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
        bindings.onTick(0.1);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
        final x = bindings.simulation.player.x;
        bindings.onTick(0.1);
        expect(bindings.simulation.player.x, x);
      });

      testWidgets('a tap while paused is ignored', (tester) async {
        await pumpGame(tester);
        final cubit = tester.element(find.byType(GameView)).read<GameCubit>()
          ..start()
          ..pause();
        await tester.pump();
        // Outside the Resume and Menu buttons.
        await tester.tapAt(const Offset(600, 100));
        cubit.resume();
        await tester.pump();
        bindings
          ..onTick(0.1)
          ..onTick(0.1);
        expect(bindings.simulation.player.x, 0);
      });
    });

    testWidgets('renders the injected scene widget', (tester) async {
      await pumpGame(tester);
      expect(find.text('fake scene'), findsOneWidget);
      expect(find.byType(GpuUnavailableView), findsNothing);
    });

    testWidgets('renders the localized fallback when the scene fails', (
      tester,
    ) async {
      await tester.pumpApp(
        GameView(
          sceneBuilder: (context, b) =>
              b.onError(context, StateError('no gpu')),
        ),
      );
      expect(find.byType(GpuUnavailableView), findsOneWidget);
      expect(find.textContaining('3D engine could not start'), findsOneWidget);
    });

    testWidgets('does not move the player without input', (tester) async {
      await pumpGame(tester);
      bindings.onTick(0.1);
      expect(bindings.simulation.player.x, 0);
      expect(bindings.simulation.player.z, 0);
    });

    testWidgets('moves the player right while D is held', (tester) async {
      await pumpGame(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
      bindings.onTick(0.1);
      expect(bindings.simulation.player.x, closeTo(Player.speed * 0.1, 1e-9));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
      bindings.onTick(0.1);
      expect(bindings.simulation.player.x, closeTo(Player.speed * 0.1, 1e-9));
    });

    testWidgets('moves the player up the screen (+Z) while W is held', (
      tester,
    ) async {
      await pumpGame(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
      bindings.onTick(0.1);
      expect(bindings.simulation.player.z, closeTo(Player.speed * 0.1, 1e-9));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
    });

    testWidgets('clamps a huge frame delta to the clock maximum', (
      tester,
    ) async {
      await pumpGame(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
      bindings.onTick(5);
      expect(
        bindings.simulation.player.x,
        closeTo(Player.speed * FrameClock.maxStep, 1e-9),
      );
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
    });

    testWidgets('ignores a zero delta', (tester) async {
      await pumpGame(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
      bindings.onTick(0);
      expect(bindings.simulation.player.x, 0);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
    });

    testWidgets('moves the player with a touch stick', (tester) async {
      await pumpGame(tester);
      final gesture = await tester.startGesture(const Offset(200, 300));
      await gesture.moveBy(const Offset(56, 0)); // full push to the right
      bindings.onTick(0.1);
      expect(bindings.simulation.player.x, closeTo(Player.speed * 0.1, 1e-9));
      await gesture.up();
      bindings.onTick(0.1);
      expect(bindings.simulation.player.x, closeTo(Player.speed * 0.1, 1e-9));
    });

    testWidgets('fires at the mouse pointer while the button is held', (
      tester,
    ) async {
      await pumpGame(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      // Right of the screen center is +X on the ground.
      await mouse.down(const Offset(600, 300));
      bindings.onTick(0.1);
      final shot = bindings.simulation.projectiles.single;
      expect(shot.velocityX, greaterThan(0));
      expect(shot.velocityZ.abs(), lessThan(1e-3));
      await mouse.up();
    });

    testWidgets('does not fire without the mouse button', (tester) async {
      await pumpGame(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(600, 300));
      addTearDown(mouse.removePointer);
      await mouse.moveTo(const Offset(650, 300));
      bindings.onTick(0.1);
      expect(bindings.simulation.projectiles, isEmpty);
    });

    testWidgets('a touch on the arena only moves, it does not shoot', (
      tester,
    ) async {
      await pumpGame(tester);
      final finger = await tester.startGesture(
        tester.getCenter(find.text('fake scene')),
      );
      await finger.moveBy(const Offset(60, 0));
      await tester.pump();
      bindings.onTick(0.1);
      expect(bindings.simulation.player.x, greaterThan(0));
      expect(bindings.simulation.projectiles, isEmpty);
      await finger.up();
    });

    group('joypad', () {
      late GameCubit cubit;

      Future<void> pumpPhone(
        WidgetTester tester, {
        Size size = const Size(400, 850),
      }) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpApp(
          GameView(
            touchControls: true,
            sceneBuilder: (context, b) {
              bindings = b;
              return const Text('fake scene');
            },
          ),
        );
        cubit = tester.element(find.byType(GameView)).read<GameCubit>()
          ..start();
        await tester.pump();
      }

      testWidgets('a tall screen puts the HUD above and the pad below', (
        tester,
      ) async {
        await pumpPhone(tester);
        final arena = tester.getRect(find.text('fake scene'));
        final pad = tester.getRect(find.byType(Joypad));
        expect(
          tester.getRect(find.byType(Hud)).bottom,
          lessThanOrEqualTo(arena.top),
        );
        expect(pad.bottom, 850);
        expect(pad.height, Joypad.height);
      });

      testWidgets('a wide screen draws them over the arena', (tester) async {
        await pumpPhone(tester, size: const Size(850, 400));
        expect(bindings.camera.position.y, arenaCameraHeight);
        expect(tester.getRect(find.byType(Joypad)).bottom, 400);
      });

      testWidgets('the stick moves the player without shooting', (
        tester,
      ) async {
        await pumpPhone(tester);
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(PadStick)),
        );
        await finger.moveBy(const Offset(60, 0));
        await tester.pump();
        bindings.onTick(0.1);
        expect(bindings.simulation.player.x, greaterThan(0));
        expect(bindings.simulation.projectiles, isEmpty);

        await finger.up();
        await tester.pump();
        final x = bindings.simulation.player.x;
        bindings.onTick(0.1);
        expect(bindings.simulation.player.x, x);
      });

      testWidgets('the button shoots the way the player faces', (tester) async {
        await pumpPhone(tester);
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(ShootButton)),
        );
        bindings.onTick(0.1);
        expect(bindings.simulation.projectiles, hasLength(1));
        await finger.up();
        bindings
          ..onTick(0.1)
          ..onTick(0.1)
          ..onTick(0.1);
        expect(bindings.simulation.projectiles, hasLength(1));
      });

      testWidgets('dragging the button aims the shots', (tester) async {
        await pumpPhone(tester);
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(ShootButton)),
        );
        await finger.moveBy(const Offset(-60, 0));
        await tester.pump();
        bindings.onTick(0.1);
        final shot = bindings.simulation.projectiles.single;
        expect(shot.velocityX, lessThan(0));
        expect(shot.velocityZ, closeTo(0, 1e-6));
        expect(bindings.simulation.player.x, 0);
        await finger.up();
      });

      testWidgets('a quick press between two frames still shoots', (
        tester,
      ) async {
        await pumpPhone(tester);
        await tester.tap(find.byType(ShootButton));
        bindings.onTick(0.1);
        expect(bindings.simulation.projectiles, hasLength(1));
      });

      testWidgets('both can be held at once', (tester) async {
        await pumpPhone(tester);
        final move = await tester.startGesture(
          tester.getCenter(find.byType(PadStick)),
        );
        await move.moveBy(const Offset(0, -60));
        final shoot = await tester.startGesture(
          tester.getCenter(find.byType(ShootButton)),
        );
        bindings.onTick(0.1);
        expect(bindings.simulation.player.z, greaterThan(0));
        expect(bindings.simulation.projectiles, hasLength(1));
        await move.up();
        await shoot.up();
      });

      testWidgets('pausing lets go of both', (tester) async {
        await pumpPhone(tester);
        final move = await tester.startGesture(
          tester.getCenter(find.byType(PadStick)),
        );
        await move.moveBy(const Offset(60, 0));
        await tester.startGesture(tester.getCenter(find.byType(ShootButton)));
        bindings.onTick(0.1);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.status, GameStatus.playing);

        final x = bindings.simulation.player.x;
        bindings
          ..onTick(0.1)
          ..onTick(0.3)
          ..onTick(0.3);
        expect(bindings.simulation.player.x, x);
        expect(bindings.simulation.projectiles, isEmpty);
      });

      testWidgets('tapping the arena still walks there', (tester) async {
        await pumpPhone(tester);
        final arena = tester.getCenter(find.text('fake scene'));
        await tester.tapAt(arena + const Offset(80, 0));
        bindings.onTick(0.1);
        expect(bindings.simulation.player.x, greaterThan(0));
      });

      testWidgets('a screen reader can press the shoot button', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpPhone(tester);
        tester.semantics.tap(find.semantics.byLabel('Shoot, drag to aim'));
        bindings.onTick(0.1);
        expect(bindings.simulation.projectiles, hasLength(1));
        handle.dispose();
      });
    });
  });
}
