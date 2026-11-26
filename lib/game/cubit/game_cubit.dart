import 'package:bloc/bloc.dart';
import 'package:zombie_shooter/game/cubit/game_state.dart';

/// Holds the coarse UI state of the game. A stub for now; later phases add
/// score, health and status transitions.
class GameCubit extends Cubit<GameState> {
  new() : super(const GameState());
}
