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
  void start() {
    if (isClosed) return;
    emit(const GameState(status: GameStatus.playing));
  }

  /// Freezes the run. Ignored unless a run is in progress.
  void pause() {
    if (!_isPlaying) return;
    emit(state.copyWith(status: GameStatus.paused));
  }

  /// Continues a paused run. Ignored in any other status.
  void resume() {
    if (!_isPaused) return;
    emit(state.copyWith(status: GameStatus.playing));
  }

  /// Pauses a running game, or resumes a paused one.
  void togglePause() => _isPaused ? resume() : pause();

  /// Returns to the menu.
  void toMenu() {
    if (isClosed) return;
    emit(const GameState());
  }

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

  bool get _isPaused => !isClosed && state.status == GameStatus.paused;

  bool get _isPlaying => !isClosed && state.status == GameStatus.playing;
}
