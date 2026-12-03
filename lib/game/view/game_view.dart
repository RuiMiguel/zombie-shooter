import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_scene/scene.dart' show PerspectiveCamera;
// Flutter's physics library also has a `Simulation`; ours is the game's.
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/input/keyboard_input.dart';
import 'package:zombie_shooter/game/input/pointer_aim.dart';
import 'package:zombie_shooter/game/input/virtual_stick.dart';
import 'package:zombie_shooter/game/simulation/frame_clock.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';
import 'package:zombie_shooter/game/simulation/simulation.dart';
import 'package:zombie_shooter/game/simulation/simulation_event.dart';
import 'package:zombie_shooter/game/simulation/spawner.dart';
import 'package:zombie_shooter/game/view/arena.dart';
import 'package:zombie_shooter/game/view/gpu_unavailable_view.dart';
import 'package:zombie_shooter/game/view/hud.dart';

/// Builds the widget shown when the 3D engine fails to start.
typedef GpuErrorBuilder = Widget Function(BuildContext context, Object error);

/// What the scene widget needs from [GameView].
class SceneBindings {
  const new({
    required this.simulation,
    required this.onTick,
    required this.onError,
  });

  /// The game state to draw.
  final Simulation simulation;

  /// The scene calls this once per rendered frame with the seconds since the
  /// previous frame. It advances the [simulation].
  final void Function(double deltaSeconds) onTick;

  /// The scene calls this when the engine fails to start.
  final GpuErrorBuilder onError;
}

/// Builds the widget that renders the 3D scene.
///
/// A scene cannot render under `flutter test` (it needs a GPU), so [GameView]
/// receives the scene widget as a parameter. The app passes the real one; tests
/// pass a fake.
typedef SceneWidgetBuilder = Widget Function(
  BuildContext context,
  SceneBindings bindings,
);

/// Owns the [Simulation] and the input state, and hosts the scene.
class GameView extends StatefulWidget {
  const new({required this.sceneBuilder, super.key});

  final SceneWidgetBuilder sceneBuilder;

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> {
  late final Simulation _simulation;
  final _clock = FrameClock();
  final _keyboard = KeyboardMovement();
  final _stick = StickMovement();
  final _aim = PointerAim();
  final PerspectiveCamera _camera = buildArenaCamera();
  Size _viewSize = Size.zero;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<GameCubit>();
    _simulation = Simulation(
      spawner: Spawner(arenaSize: arenaSize),
      onEvent: (event) => switch (event) {
        ZombieKilled(:final points) => cubit.zombieKilled(points),
        PlayerHit(:final remainingHealth) => cubit.playerHit(remainingHealth),
        PlayerDied() => cubit.playerDied(),
      },
    );
  }

  void _onTick(double deltaSeconds) {
    final step = _clock.advance(deltaSeconds);
    if (step == 0) return;
    _simulation.step(step, _readInput());
  }

  /// Combines every device into one [InputSnapshot].
  InputSnapshot _readInput() {
    // A held mouse button fires at the pointer. A touch (the stick is down)
    // fires automatically at the nearest zombie. Which one applies is decided
    // by the pointer events themselves, so there is no "input mode" to track.
    final mouseFiring = _aim.isFiring;
    final pointer = _aim.position;
    final aim = mouseFiring && pointer != null && !_viewSize.isEmpty
        ? screenToGround(_camera, pointer, _viewSize)
        : null;
    return InputSnapshot(
      // Keyboard and stick both contribute. The simulation limits the total.
      moveX: _keyboard.x + _stick.x,
      moveZ: _keyboard.z + _stick.z,
      firing: mouseFiring || _stick.isActive,
      autoAim: !mouseFiring && _stick.isActive,
      aim: aim,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          // The scene fills this space; aiming needs its size to turn a mouse
          // position into a ray.
          _viewSize = constraints.biggest;
          return KeyboardInput(
            movement: _keyboard,
            child: PointerAimInput(
              aim: _aim,
              child: VirtualStick(
                stick: _stick,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    widget.sceneBuilder(
                      context,
                      SceneBindings(
                        simulation: _simulation,
                        onTick: _onTick,
                        onError: (context, error) => const GpuUnavailableView(),
                      ),
                    ),
                    // Touches fall through the HUD to the input below.
                    const IgnorePointer(child: Hud()),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
