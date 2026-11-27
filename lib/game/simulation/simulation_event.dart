/// Something that happened during a `Simulation.step`, reported to whoever
/// listens (the game cubit). The simulation never talks to the UI directly.
sealed class SimulationEvent {
  const new();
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
