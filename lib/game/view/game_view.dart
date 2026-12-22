import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_scene/scene.dart' show PerspectiveCamera;
// Flutter's physics library also has a `Simulation`; ours is the game's.
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:zombie_shooter/game/audio/game_audio.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/input/keyboard_input.dart';
import 'package:zombie_shooter/game/input/pointer_aim.dart';
import 'package:zombie_shooter/game/input/trigger.dart';
import 'package:zombie_shooter/game/input/virtual_stick.dart';
import 'package:zombie_shooter/game/simulation/frame_clock.dart';
import 'package:zombie_shooter/game/simulation/input_resolver.dart';
import 'package:zombie_shooter/game/simulation/input_snapshot.dart';
import 'package:zombie_shooter/game/simulation/simulation.dart';
import 'package:zombie_shooter/game/simulation/simulation_event.dart';
import 'package:zombie_shooter/game/simulation/spawner.dart';
import 'package:zombie_shooter/game/view/arena.dart';
import 'package:zombie_shooter/game/view/fps_counter.dart';
import 'package:zombie_shooter/game/view/fps_overlay.dart';
import 'package:zombie_shooter/game/view/gpu_unavailable_view.dart';
import 'package:zombie_shooter/game/view/hud.dart';
import 'package:zombie_shooter/game/view/joypad.dart';
import 'package:zombie_shooter/game/view/pause_button.dart';
import 'package:zombie_shooter/game/view/pause_view.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

/// Builds the widget shown when the 3D engine fails to start.
typedef GpuErrorBuilder = Widget Function(BuildContext context, Object error);

/// What the scene widget needs from [GameView].
class SceneBindings {
  const new({
    required this.simulation,
    required this.camera,
    required this.onTick,
    required this.onError,
    this.shadows = true,
  });

  /// Whether the sun casts shadows, as chosen in the menu.
  final bool shadows;

  /// The game state to draw.
  final Simulation simulation;

  /// The camera to render through. Aiming uses the same one.
  final PerspectiveCamera camera;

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
  const new({
    required this.sceneBuilder,
    this.audio = const SilentAudio(),
    this.touchControls,
    super.key,
  });

  final SceneWidgetBuilder sceneBuilder;

  /// Whether to draw the joypad. By default, on phones and tablets.
  final bool? touchControls;

  /// The sounds. Music plays while this view is on screen.
  final GameAudio audio;

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> {
  late final GameCubit _cubit;

  /// Read once: the menu, where it changes, is not on screen during a run.
  late final bool _shadows;
  late final Simulation _simulation;
  late final AppLifecycleListener _lifecycle;
  final _focus = FocusNode(debugLabel: 'game input');
  final _clock = FrameClock();
  final _keyboard = KeyboardMovement();
  final _stick = StickMovement();

  /// The stick under a finger on the arena when the joypad is shown: it is
  /// not drawn or read, only its tap (to walk there) is used.
  final _tapStick = StickMovement();
  final _trigger = Trigger();

  /// Keeps the scene alive when turning the phone rearranges the screen.
  final GlobalKey<State<StatefulWidget>> _arenaKey = GlobalKey();
  final _aim = PointerAim();
  final _resolver = InputResolver();
  final _fps = FpsCounter();

  /// The one camera: the scene renders through it and aiming unprojects
  /// through it, so the two can never disagree.
  final PerspectiveCamera _camera = buildArenaCamera();
  Size _viewSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<GameCubit>();
    _shadows = context.read<SettingsCubit>().state.shadows;
    _simulation = Simulation(
      spawner: Spawner(arenaSize: arenaSize),
      walls: arenaWalls,
      onEvent: (event) => switch (event) {
        ShotFired() => widget.audio.shoot(),
        ZombieKilled(:final points) => _cubit.zombieKilled(points),
        Impact(:final sound) => widget.audio.hit(sound),
        PlayerHit(:final remainingHealth) => _cubit.playerHit(remainingHealth),
        PlayerDied() => _cubit.playerDied(),
      },
    );
    widget.audio.startMusic();
    // Leaving the app (Alt-Tab, another tab, the home button) pauses the game.
    _lifecycle = AppLifecycleListener(onInactive: _pause);
  }

  @override
  void dispose() {
    // Leaving `playing` (game over, back to the menu) ends the music.
    widget.audio.stopMusic();
    _lifecycle.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _touchControls =>
      widget.touchControls ??
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Lets go of everything held: a release can be lost in an interruption.
  void _releaseInput() {
    _aim.release();
    _trigger.release();
    _stick.end();
  }

  void _pause() {
    _releaseInput();
    _cubit.pause();
  }

  void _togglePause() {
    if (_cubit.state.status == GameStatus.playing) _releaseInput();
    _cubit.togglePause();
  }

  void _onResumed() {
    // The first frame back reports the whole pause as its delta: drop it.
    _clock.markResumed();
    _focus.requestFocus();
  }

  void _onTick(double deltaSeconds) {
    _fps.tick(deltaSeconds);
    if (_cubit.state.status == GameStatus.paused) return;
    final step = _clock.advance(deltaSeconds);
    if (step == 0) return;
    _simulation.step(step, _readInput());
  }

  void _onTap(Offset position) {
    if (_cubit.state.status == GameStatus.paused || _viewSize.isEmpty) return;
    _resolver.walkTo(screenToGround(_camera, position, _viewSize));
  }

  /// Reads every device and lets the [InputResolver] combine them.
  InputSnapshot _readInput() {
    final pointer = _aim.position;
    final aim = _aim.isFiring && pointer != null && !_viewSize.isEmpty
        ? screenToGround(_camera, pointer, _viewSize)
        : null;
    return _resolver.resolve(
      keyboardX: _keyboard.x,
      keyboardZ: _keyboard.z,
      stickX: _stick.x,
      stickZ: _stick.z,
      shootButton: _trigger.consume(),
      shootDirection: _trigger.direction,
      mouseFiring: _aim.isFiring,
      aim: aim,
      player: (x: _simulation.player.x, z: _simulation.player.z),
    );
  }

  @override
  Widget build(BuildContext context) {
    final paused =
        context.select<GameCubit, GameStatus>((cubit) => cubit.state.status) ==
        GameStatus.paused;
    return BlocListener<GameCubit, GameState>(
      listenWhen: (previous, current) =>
          (previous.status == GameStatus.paused) !=
          (current.status == GameStatus.paused),
      listener: (context, state) {
        if (state.status == GameStatus.paused) {
          widget.audio.pauseMusic();
        } else {
          widget.audio.resumeMusic();
          _onResumed();
        }
      },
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
                builder: (context, constraints) => _buildLayout(
                  context,
                  portrait: constraints.maxHeight > constraints.maxWidth,
                ),
              ),
              // Outside the input widgets, so pressing its buttons is never
              // read as a shot, a stick or a tap-to-walk.
              if (paused) const PauseView() else const PauseButton(),
            ],
          ),
        ),
      ),
    );
  }

  /// A tall touch screen gets the HUD above the arena and the joypad below it.
  /// Otherwise the arena fills the screen and they are drawn over it.
  Widget _buildLayout(BuildContext context, {required bool portrait}) {
    final arena = KeyedSubtree(key: _arenaKey, child: _buildArena(context));
    if (_touchControls && portrait) {
      return Column(
        children: [
          // Leaves room for the pause button on the right.
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 8, 64, 8),
            child: Hud(maxWidth: 420),
          ),
          Expanded(child: arena),
          Joypad(stick: _stick, trigger: _trigger),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        arena,
        // Touches fall through the HUD to the input below.
        const Positioned(
          left: 8,
          top: 8,
          right: 64,
          child: IgnorePointer(child: Hud()),
        ),
        if (_touchControls)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Joypad(stick: _stick, trigger: _trigger),
          ),
      ],
    );
  }

  /// The scene and the input that happens on it.
  Widget _buildArena(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Aiming needs the scene's size to turn a position into a ray.
        _viewSize = constraints.biggest;
        // A narrow screen needs the camera higher to show enough.
        fitArenaCamera(_camera, _viewSize);
        return KeyboardInput(
          movement: _keyboard,
          focusNode: _focus,
          child: PointerAimInput(
            aim: _aim,
            child: VirtualStick(
              stick: _touchControls ? _tapStick : _stick,
              visible: !_touchControls,
              onTap: _onTap,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Semantics(
                    label: context.l10n.gameAreaLabel,
                    child: widget.sceneBuilder(
                      context,
                      SceneBindings(
                        simulation: _simulation,
                        camera: _camera,
                        shadows: _shadows,
                        onTick: _onTick,
                        onError: (context, error) => const GpuUnavailableView(),
                      ),
                    ),
                  ),
                  // A debugging aid, halfway down the right edge: clear of
                  // the HUD, the pause button and the joypad.
                  Align(
                    alignment: Alignment.centerRight,
                    child: FpsOverlay(counter: _fps),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
