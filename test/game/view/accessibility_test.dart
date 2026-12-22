import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/input/trigger.dart';
import 'package:zombie_shooter/game/input/virtual_stick.dart';
import 'package:zombie_shooter/game/view/fps_counter.dart';
import 'package:zombie_shooter/game/view/fps_overlay.dart';
import 'package:zombie_shooter/game/view/game_over_view.dart';
import 'package:zombie_shooter/game/view/hud.dart';
import 'package:zombie_shooter/game/view/joypad.dart';
import 'package:zombie_shooter/game/view/menu_view.dart';
import 'package:zombie_shooter/game/view/pause_button.dart';
import 'package:zombie_shooter/game/view/pause_view.dart';

import '../../helpers/helpers.dart';

class _MockGameCubit extends MockCubit<GameState> implements GameCubit;

void main() {
  late _MockGameCubit cubit;

  setUp(() {
    cubit = _MockGameCubit();
    when(() => cubit.state).thenReturn(
      const GameState(status: GameStatus.playing, score: 30, health: 70),
    );
  });

  final screens = <String, Widget>{
    'MenuView': const MenuView(),
    'GameOverView': const GameOverView(),
    'PauseView': const PauseView(),
    'PauseButton': const PauseButton(),
    'Joypad': Joypad(stick: StickMovement(), trigger: Trigger()),
    'Hud': const Hud(),
  };

  group('accessibility', () {
    for (final MapEntry(:key, :value) in screens.entries) {
      group(key, () {
        testWidgets('meets tap target and label guidelines', (tester) async {
          final handle = tester.ensureSemantics();
          await tester.pumpApp(value, gameCubit: cubit);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          handle.dispose();
        });

        testWidgets('fits at text scale 2.0', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          await tester.pumpApp(value, gameCubit: cubit);
          expect(tester.takeException(), isNull);
        });
      });
    }

    testWidgets('Enter starts the game from the menu, with no pointer', (
      tester,
    ) async {
      await tester.pumpApp(const MenuView(), gameCubit: cubit);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      verify(() => cubit.start()).called(1);
    });

    testWidgets('a screen reader does not read the frame rate', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(FpsOverlay(counter: FpsCounter()), gameCubit: cubit);
      expect(find.bySemanticsLabel(RegExp('fps')), findsNothing);
      handle.dispose();
    });

    testWidgets('the HUD reads score and health as one node', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(const Hud(), gameCubit: cubit);
      final label = tester.getSemantics(find.text('Score: 30')).label;
      expect(label, contains('Score: 30'));
      expect(label, contains('Health: 70'));
      handle.dispose();
    });

    testWidgets('announces damage, and only damage', (tester) async {
      final announcements = <Object?>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
            message,
          ) async {
            announcements.add(message);
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              null,
            ),
      );
      whenListen(
        cubit,
        Stream.fromIterable(const [
          GameState(status: GameStatus.playing, score: 40),
          GameState(status: GameStatus.playing, score: 40, health: 90),
        ]),
        initialState: const GameState(status: GameStatus.playing),
      );
      await tester.pumpApp(const Hud(), gameCubit: cubit);
      await tester.pump();
      expect(announcements.toString(), contains('Health: 90'));
      expect(announcements.toString(), isNot(contains('Health: 100')));
    });

    testWidgets('the HUD fits at text scale 2.0', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpApp(const Hud(), gameCubit: cubit);
      expect(tester.takeException(), isNull);
    });

    testWidgets('game over is announced as a live region', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(const GameOverView(), gameCubit: cubit);
      final data = tester.getSemantics(find.text('Game over'));
      expect(data.label, 'Game over');
      expect(data.flagsCollection.isLiveRegion, isTrue);
      expect(data.flagsCollection.isHeader, isTrue);
      handle.dispose();
    });

    testWidgets('the pause title is a heading', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(const PauseView(), gameCubit: cubit);
      expect(
        tester.getSemantics(find.text('Paused')).flagsCollection.isHeader,
        isTrue,
      );
      handle.dispose();
    });
  });
}
