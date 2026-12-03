import 'package:bloc/bloc.dart';
import 'package:zombie_shooter/game/cubit/game_state.dart';

/// Holds the coarse UI state of the game: which screen, the score and the
/// player's health.
///
/// The simulation reports what happens through simulation events; the game
/// view forwards them to the methods below. Events that arrive when no run is
/// in progress (or after the cubit is closed) are ignored.
class GameCubit extends Cubit<GameState> {
  new() : super(const GameState());

  /// Starts a fresh run. Also used to restart after game over.
  void start() => emit(const GameState(status: GameStatus.playing));

  /// Freezes the run. Ignored unless a run is in progress.
  void pause() {
    if (!_isPlaying) return;
    emit(state.copyWith(status: GameStatus.paused));
  }

  /// Continues a paused run. Ignored in any other status.
  void resume() {
    if (isClosed || state.status != GameStatus.paused) return;
    emit(state.copyWith(status: GameStatus.playing));
  }

  /// Returns to the menu.
  void toMenu() => emit(const GameState());

  /// A zombie died: add [points] to the score.
  void zombieKilled(int points) {
    if (!_isPlaying) return;
    emit(state.copyWith(score: state.score + points));
  }

  /// The player was hit and has [remainingHealth] left.
  void playerHit(int remainingHealth) {
    if (!_isPlaying) return;
    emit(state.copyWith(health: remainingHealth));
  }

  /// The player died. Emits once: later calls find the game already over.
  void playerDied() {
    if (!_isPlaying) return;
    emit(state.copyWith(status: GameStatus.gameOver));
  }

  bool get _isPlaying => !isClosed && state.status == GameStatus.playing;
}
