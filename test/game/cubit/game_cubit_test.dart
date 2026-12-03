import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/simulation/player.dart';

void main() {
  const playing = GameState(status: GameStatus.playing);

  group('GameCubit', () {
    test('starts on the menu with full health and no score', () {
      final cubit = GameCubit();
      addTearDown(cubit.close);
      expect(cubit.state.status, GameStatus.menu);
      expect(cubit.state.score, 0);
      expect(cubit.state.health, Player.maxHealth);
    });

    blocTest<GameCubit, GameState>(
      'start begins a fresh run',
      build: GameCubit.new,
      act: (cubit) => cubit.start(),
      expect: () => [playing],
    );

    blocTest<GameCubit, GameState>(
      'zombieKilled adds points while playing',
      build: GameCubit.new,
      seed: () => playing,
      act: (cubit) => cubit
        ..zombieKilled(10)
        ..zombieKilled(10),
      expect: () => [playing.copyWith(score: 10), playing.copyWith(score: 20)],
    );

    blocTest<GameCubit, GameState>(
      'playerHit updates health, and emits nothing if it did not change',
      build: GameCubit.new,
      seed: () => playing,
      act: (cubit) => cubit
        ..playerHit(90)
        ..playerHit(90),
      expect: () => [playing.copyWith(health: 90)],
    );

    blocTest<GameCubit, GameState>(
      'playerDied ends the game once',
      build: GameCubit.new,
      seed: () => playing,
      act: (cubit) => cubit
        ..playerDied()
        ..playerDied(),
      expect: () => [playing.copyWith(status: GameStatus.gameOver)],
    );

    blocTest<GameCubit, GameState>(
      'ignores events outside a run',
      build: GameCubit.new,
      act: (cubit) => cubit
        ..zombieKilled(10)
        ..playerHit(50)
        ..playerDied(),
      expect: () => <GameState>[],
    );

    blocTest<GameCubit, GameState>(
      'start after game over resets score and health',
      build: GameCubit.new,
      seed: () =>
          const GameState(status: GameStatus.gameOver, score: 80, health: 0),
      act: (cubit) => cubit.start(),
      expect: () => [playing],
    );

    blocTest<GameCubit, GameState>(
      'pause freezes a run and resume continues it, keeping score',
      build: GameCubit.new,
      seed: () => playing.copyWith(score: 40),
      act: (cubit) => cubit
        ..pause()
        ..resume(),
      expect: () => [
        playing.copyWith(score: 40, status: GameStatus.paused),
        playing.copyWith(score: 40),
      ],
    );

    blocTest<GameCubit, GameState>(
      'togglePause pauses, then resumes',
      build: GameCubit.new,
      seed: () => playing,
      act: (cubit) => cubit
        ..togglePause()
        ..togglePause(),
      expect: () => [playing.copyWith(status: GameStatus.paused), playing],
    );

    blocTest<GameCubit, GameState>(
      'events are ignored while paused',
      build: GameCubit.new,
      seed: () => playing.copyWith(status: GameStatus.paused),
      act: (cubit) => cubit
        ..zombieKilled(10)
        ..playerHit(10)
        ..playerDied()
        ..pause(),
      expect: () => <GameState>[],
    );

    blocTest<GameCubit, GameState>(
      'pause and resume do nothing outside their statuses',
      build: GameCubit.new,
      act: (cubit) => cubit
        ..pause()
        ..resume(),
      expect: () => <GameState>[],
    );

    blocTest<GameCubit, GameState>(
      'toMenu returns to a clean menu',
      build: GameCubit.new,
      seed: () => const GameState(status: GameStatus.gameOver, score: 5),
      act: (cubit) => cubit.toMenu(),
      expect: () => [const GameState()],
    );

    test('ignores events after it is closed', () async {
      final cubit = GameCubit()..start();
      await cubit.close();
      expect(() => cubit.zombieKilled(10), returnsNormally);
      expect(cubit.resume, returnsNormally);
      expect(cubit.start, returnsNormally);
      expect(cubit.toMenu, returnsNormally);
      expect(cubit.state.score, 0);
    });
  });

  group('GameState', () {
    test('supports value equality', () {
      expect(const GameState(), const GameState());
      expect(
        const GameState(),
        isNot(const GameState(status: GameStatus.playing)),
      );
    });

    test('copyWith keeps what is not replaced', () {
      const state = GameState(score: 1, health: 2);
      expect(state.copyWith(), state);
      expect(state.copyWith(score: 9).health, 2);
    });
  });
}
