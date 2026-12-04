import 'package:zombie_shooter/game/simulation/hittable.dart';

/// Something that happened during a `Simulation.step`, reported to whoever
/// listens (the game cubit). The simulation never talks to the UI directly.
sealed class SimulationEvent {
  const new();
}

/// The player fired a shot. Only the view cares (it plays a sound).
final class ShotFired extends SimulationEvent {
  const new();
}

/// Something was hit and it made a sound. Only the view cares.
final class Impact extends SimulationEvent {
  const new(this.sound);

  final HitSound sound;
}

/// A zombie was shot dead. [points] is the score it is worth.
final class ZombieKilled extends SimulationEvent {
  const new(this.points);

  final int points;
}

/// A zombie touched the player. [remainingHealth] is never below 0.
final class PlayerHit extends SimulationEvent {
  const new(this.remainingHealth);

  final int remainingHealth;
}

/// The player's health reached 0. Sent exactly once; the simulation stops.
final class PlayerDied extends SimulationEvent {
  const new();
}
