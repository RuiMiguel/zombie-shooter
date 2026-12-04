import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/view/fps_counter.dart';
import 'package:zombie_shooter/game/view/game_over_view.dart';
import 'package:zombie_shooter/game/view/hud.dart';
import 'package:zombie_shooter/game/view/menu_view.dart';

import '../../helpers/helpers.dart';

class _MockGameCubit extends MockCubit<GameState> implements GameCubit;

void main() {
  late _MockGameCubit cubit;

  setUp(() {
    cubit = _MockGameCubit();
  });

  group('MenuView', () {
    testWidgets('shows the title and starts the game', (tester) async {
      when(() => cubit.state).thenReturn(const GameState());
      await tester.pumpApp(const MenuView(), gameCubit: cubit);
      expect(find.text('Zombie Shooter'), findsOneWidget);
      await tester.tap(find.text('Start'));
      verify(() => cubit.start()).called(1);
    });
  });

  group('Hud', () {
    testWidgets('shows score and health', (tester) async {
      when(() => cubit.state).thenReturn(
        const GameState(status: GameStatus.playing, score: 30, health: 70),
      );
      await tester.pumpApp(const Hud(), gameCubit: cubit);
      expect(find.text('Score: 30'), findsOneWidget);
      expect(find.text('Health: 70'), findsOneWidget);
    });

    testWidgets('leaves the frame rate out unless given a counter', (
      tester,
    ) async {
      when(() => cubit.state)
          .thenReturn(const GameState(status: GameStatus.playing));
      await tester.pumpApp(const Hud(), gameCubit: cubit);
      expect(find.textContaining('fps'), findsNothing);
    });

    testWidgets('shows the frame rate of a counter and follows it', (
      tester,
    ) async {
      when(() => cubit.state)
          .thenReturn(const GameState(status: GameStatus.playing));
      final counter = FpsCounter();
      await tester.pumpApp(Hud(fps: counter), gameCubit: cubit);
      expect(find.text('0 fps'), findsOneWidget);
      counter.fps.value = 42;
      await tester.pump();
      expect(find.text('42 fps'), findsOneWidget);
    });
  });

  group('GameOverView', () {
    setUp(() {
      when(() => cubit.state).thenReturn(
        const GameState(status: GameStatus.gameOver, score: 120, health: 0),
      );
    });

    testWidgets('shows the final score', (tester) async {
      await tester.pumpApp(const GameOverView(), gameCubit: cubit);
      expect(find.text('Game over'), findsOneWidget);
      expect(find.text('Final score: 120'), findsOneWidget);
    });

    testWidgets('Play again restarts', (tester) async {
      await tester.pumpApp(const GameOverView(), gameCubit: cubit);
      await tester.tap(find.text('Play again'));
      verify(() => cubit.start()).called(1);
    });

    testWidgets('Menu returns to the menu', (tester) async {
      await tester.pumpApp(const GameOverView(), gameCubit: cubit);
      await tester.tap(find.text('Menu'));
      verify(() => cubit.toMenu()).called(1);
    });
  });
}
