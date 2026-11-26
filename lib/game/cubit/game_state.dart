import 'package:equatable/equatable.dart';

/// The coarse phase the game is in. Drives which screen is shown.
enum GameStatus { menu, playing, paused, gameOver }

/// UI-level game state.
///
/// Only coarse values live here. Per-frame data (positions, rotations) never
/// goes through bloc: it changes 60 times a second and belongs to the engine's
/// own tick loop.
class GameState extends Equatable {
  const new({this.status = GameStatus.menu});

  final GameStatus status;

  @override
  List<Object> get props => [status];
}
