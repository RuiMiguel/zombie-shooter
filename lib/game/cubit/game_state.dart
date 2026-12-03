import 'package:equatable/equatable.dart';
import 'package:zombie_shooter/game/simulation/player.dart';

/// The coarse phase the game is in. Drives which screen is shown.
enum GameStatus { menu, playing, paused, gameOver }

/// UI-level game state.
///
/// Only coarse values live here. Per-frame data (positions, rotations) never
/// goes through bloc: it changes 60 times a second and belongs to the engine's
/// own tick loop.
class GameState extends Equatable {
  const new({
    this.status = GameStatus.menu,
    this.score = 0,
    this.health = Player.maxHealth,
  });

  final GameStatus status;
  final int score;
  final int health;

  GameState copyWith({GameStatus? status, int? score, int? health}) {
    return GameState(
      status: status ?? this.status,
      score: score ?? this.score,
      health: health ?? this.health,
    );
  }

  @override
  List<Object> get props => [status, score, health];
}
