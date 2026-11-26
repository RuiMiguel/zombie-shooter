import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';

void main() {
  group('GameCubit', () {
    test('starts on the menu', () {
      final cubit = GameCubit();
      addTearDown(cubit.close);
      expect(cubit.state, const GameState());
      expect(cubit.state.status, GameStatus.menu);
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
  });
}
