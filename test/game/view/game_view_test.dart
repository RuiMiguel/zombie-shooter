import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/simulation/frame_clock.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/simulation_event.dart';
import 'package:zombie_shooter/game/view/game_view.dart';
import 'package:zombie_shooter/game/view/gpu_unavailable_view.dart';

import '../../helpers/helpers.dart';

void main() {
  group('GameView', () {
    late SceneBindings bindings;

    Future<void> pumpGame(WidgetTester tester) {
      return tester.pumpApp(
        GameView(
          sceneBuilder: (context, b) {
            bindings = b;
            return const Text('fake scene');
          },
        ),
      );
    }

    testWidgets('shows the HUD over the scene', (tester) async {
      await pumpGame(tester);
      expect(find.text('Score: 0'), findsOneWidget);
      expect(find.text('Health: 100'), findsOneWidget);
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
      expect(shot.velocityZ.abs(), lessThan(1e-6));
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

    testWidgets('a touch auto-aims, and with no zombies fires nothing', (
      tester,
    ) async {
      await pumpGame(tester);
      final touch = await tester.startGesture(const Offset(200, 300));
      bindings.onTick(0.1);
      expect(bindings.simulation.projectiles, isEmpty);
      await touch.up();
    });
  });
}
