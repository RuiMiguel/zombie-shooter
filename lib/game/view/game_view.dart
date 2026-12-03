import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_scene/scene.dart' show PerspectiveCamera;
// Flutter's physics library also has a `Simulation`; ours is the game's.
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/input/keyboard_input.dart';
import 'package:zombie_shooter/game/input/pointer_aim.dart';
import 'package:zombie_shooter/game/input/virtual_stick.dart';
import 'package:zombie_shooter/game/simulation/aiming.dart';
import 'package:zombie_shooter/game/simulation/frame_clock.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';
import 'package:zombie_shooter/game/simulation/simulation.dart';
import 'package:zombie_shooter/game/simulation/simulation_event.dart';
import 'package:zombie_shooter/game/simulation/spawner.dart';
import 'package:zombie_shooter/game/view/arena.dart';
import 'package:zombie_shooter/game/view/gpu_unavailable_view.dart';
import 'package:zombie_shooter/game/view/hud.dart';
import 'package:zombie_shooter/game/view/pause_view.dart';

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
  late final GameCubit _cubit;
  late final Simulation _simulation;
  late final AppLifecycleListener _lifecycle;
  final _focus = FocusNode(debugLabel: 'game input');
  final _clock = FrameClock();
  final _keyboard = KeyboardMovement();
  final _stick = StickMovement();
  final _aim = PointerAim();
  final PerspectiveCamera _camera = buildArenaCamera();
  Size _viewSize = Size.zero;

  /// Where a touch tap asked the player to walk, until reached or overridden.
  GroundPoint? _walkTarget;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<GameCubit>();
    _simulation = Simulation(
      spawner: Spawner(arenaSize: arenaSize),
      onEvent: (event) => switch (event) {
        ZombieKilled(:final points) => _cubit.zombieKilled(points),
        PlayerHit(:final remainingHealth) => _cubit.playerHit(remainingHealth),
        PlayerDied() => _cubit.playerDied(),
      },
    );
    // Leaving the app (Alt-Tab, another tab, the home button) pauses the game.
    _lifecycle = AppLifecycleListener(onInactive: _pause);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _pause() {
    // A mouse button released outside the window is never reported.
    _aim.release();
    _cubit.pause();
  }

  void _togglePause() {
    if (_cubit.state.status == GameStatus.paused) {
      _cubit.resume();
    } else {
      _pause();
    }
  }

  void _onResumed() {
    // The first frame back reports the whole pause as its delta: drop it.
    _clock.markResumed();
    _focus.requestFocus();
  }

  void _onTick(double deltaSeconds) {
    if (_cubit.state.status == GameStatus.paused) return;
    final step = _clock.advance(deltaSeconds);
    if (step == 0) return;
    _simulation.step(step, _readInput());
  }

  void _onTap(Offset position) {
    if (_cubit.state.status == GameStatus.paused || _viewSize.isEmpty) return;
    _walkTarget = screenToGround(_camera, position, _viewSize);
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
    // Keyboard and stick both contribute. The simulation limits the total.
    final moveX = _keyboard.x + _stick.x;
    final moveZ = _keyboard.z + _stick.z;
    // Steering by hand cancels a tap-to-walk.
    if (moveX != 0 || moveZ != 0) _walkTarget = null;
    final walkTo = _walkTarget;
    if (walkTo != null) {
      final dx = walkTo.x - _simulation.player.x;
      final dz = walkTo.z - _simulation.player.z;
      // Arrived (the simulation stops exactly on the target, give or take
      // floating point error).
      if (dx * dx + dz * dz < 1e-6) _walkTarget = null;
    }
    return InputSnapshot(
      moveX: moveX,
      moveZ: moveZ,
      firing: mouseFiring || _stick.isActive,
      autoAim: !mouseFiring && _stick.isActive,
      aim: aim,
      walkTo: _walkTarget,
    );
  }

  @override
  Widget build(BuildContext context) {
    final paused =
        context.select<GameCubit, GameStatus>((cubit) => cubit.state.status) ==
        GameStatus.paused;
    return BlocListener<GameCubit, GameState>(
      listenWhen: (previous, current) =>
          previous.status == GameStatus.paused &&
          current.status == GameStatus.playing,
      listener: (context, state) => _onResumed(),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _togglePause,
          const SingleActivator(LogicalKeyboardKey.keyP): _togglePause,
        },
        child: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  // The scene fills this space; aiming needs its size to turn
                  // a mouse position into a ray.
                  _viewSize = constraints.biggest;
                  return KeyboardInput(
                    movement: _keyboard,
                    focusNode: _focus,
                    child: PointerAimInput(
                      aim: _aim,
                      child: VirtualStick(
                        stick: _stick,
                        onTap: _onTap,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            widget.sceneBuilder(
                              context,
                              SceneBindings(
                                simulation: _simulation,
                                onTick: _onTick,
                                onError: (context, error) =>
                                    const GpuUnavailableView(),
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
              // Outside the input widgets, so pressing its buttons is never
              // read as a shot, a stick or a tap-to-walk.
              if (paused) const PauseView(),
            ],
          ),
        ),
      ),
    );
  }
}
