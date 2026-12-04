// coverage:ignore-file
// This is the only file that builds a real `SceneView`, which needs a GPU and
// cannot run under `flutter test`.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/simulation/projectile.dart';
import 'package:zombie_shooter/game/simulation/simulation.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';
import 'package:zombie_shooter/game/view/arena.dart';
import 'package:zombie_shooter/game/view/entity_nodes.dart';
import 'package:zombie_shooter/game/view/game_view.dart';
import 'package:zombie_shooter/game/view/hit_blend.dart';
import 'package:zombie_shooter/game/view/render_quality.dart';

/// The real [SceneWidgetBuilder]: a [SceneView] showing the arena and player.
Widget buildGameScene(BuildContext context, SceneBindings bindings) {
  return _GameScene(bindings: bindings);
}

class _GameScene extends StatefulWidget {
  const new({required this.bindings});

  final SceneBindings bindings;

  @override
  State<_GameScene> createState() => _GameSceneState();
}

class _GameSceneState extends State<_GameScene> {
  /// The model of each zombie type, made outside the game (see tools/models).
  static const Map<ZombieType, String> _zombieModelPaths = {
    ZombieType.basic: 'assets/models/zombie.glb',
    ZombieType.fast: 'assets/models/fast.glb',
    ZombieType.brute: 'assets/models/brute.glb',
  };

  /// How much each model is scaled so it fills its collision circle: the
  /// basic zombie is 1.6 m tall, the fast one 1 m and the brute 1.75 m but
  /// much wider.
  static const Map<ZombieType, double> _zombieModelScales = {
    ZombieType.basic: 1.2,
    ZombieType.fast: 1.15,
    ZombieType.brute: 1.8,
  };

  /// How much the soldier model (1.75 m tall) is scaled: the same as the basic
  /// zombie, so they stand about as tall.
  static const double _playerModelScale = 1.2;

  final math.Random _random = math.Random();

  /// Phones may skip the models' walk animations (see [RenderQuality]).
  final RenderQuality _quality = RenderQuality.forPlatform(
    defaultTargetPlatform,
  );

  Scene? _scene;
  Node? _playerNode;

  /// The soldier's walk clips, played only while the player is moving.
  List<AnimationClip> _playerWalk = const [];
  double _lastPlayerX = 0;
  double _lastPlayerZ = 0;
  ProjectileNodes? _projectileNodes;
  ZombieNodes? _zombieNodes;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    Scene? created;
    try {
      final scene = created = Scene();
      // Geometry and materials use the engine's shader bundle, so wait for the
      // shared static resources before creating them.
      await Scene.initializeStaticResources();
      final player = _modelNode(
        await loadScene('assets/models/player.glb'),
        centerY: playerCapsuleHeight / 2 + Player.radius,
        scale: _playerModelScale,
      );
      // Unlike a zombie, the soldier stands still when the player does.
      final playerWalk = _walkClips(player.children.single);
      // One mesh shared by every bullet node: geometry and material are GPU
      // resources, so they are created once, not per shot.
      final bulletMesh = Mesh(
        SphereGeometry(radius: Projectile.radius),
        UnlitMaterial()..baseColorFactor = Vector4(1, 0.9, 0.3, 1),
      );
      final projectileNodes = ProjectileNodes(
        create: (_) => Node(mesh: bulletMesh),
        onAdd: scene.add,
        onRemove: scene.remove,
        place: syncProjectileNode,
      );
      // `loadScene` reads the converted .glb; `clone` makes one copy per
      // zombie, sharing its geometry and materials.
      final zombieModels = {
        for (final entry in _zombieModelPaths.entries)
          entry.key: await loadScene(entry.value),
      };
      final zombieNodes = ZombieNodes(
        create: (zombie) =>
            _zombieNode(zombieModels[zombie.type]!.clone(), zombie),
        onAdd: scene.add,
        onRemove: scene.remove,
        place: syncZombieNode,
      );
      // A light is a component: attach it to a node and it follows that node.
      player.addComponent(PointLightComponent(buildPlayerLight()));
      _setAtmosphere(scene);
      scene
        // A scene can hold one light directly. It lights every lit material.
        ..directionalLight = buildArenaLight()
        ..add(_ground())
        ..add(player);
      // Walls never move: build each node once, from the simulation's list.
      for (final wall in widget.bindings.simulation.walls) {
        final node = _shape(
          CuboidGeometry(
            Vector3(wall.halfWidth * 2, wallHeight, wall.halfDepth * 2),
          ),
          _lit(Vector4(0.45, 0.45, 0.5, 1), roughness: 0.9),
        );
        syncWallNode(node, wall);
        scene.add(node);
      }
      if (!mounted) {
        scene.dispose();
        return;
      }
      setState(() {
        _scene = scene;
        _playerNode = player;
        _playerWalk = playerWalk;
        _projectileNodes = projectileNodes;
        _zombieNodes = zombieNodes;
      });
    } on Object catch (error) {
      // Loading failed part way: release what the scene already holds.
      created?.dispose();
      if (mounted) setState(() => _error = error);
    }
  }

  /// Wraps [model] (feet at its origin) in a node placed like a capsule whose
  /// center is [centerY] above the ground, so `syncZombieNode` and
  /// `syncPlayerNode` can move and turn it like any other entity.
  Node _modelNode(
    Node model, {
    required double centerY,
    required double scale,
  }) {
    model
      ..position = Vector3(0, -centerY, 0)
      // The model's front ends up facing -Z in the scene, opposite to the
      // heading convention (0 looks along +Z), so turn it half a turn.
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), math.pi)
      ..scale = Vector3.all(scale);
    return Node()..add(model);
  }

  /// A zombie: its model, walking from a random point of the cycle so they do
  /// not all step in unison.
  Node _zombieNode(Node model, Zombie zombie) {
    final type = zombie.type;
    final node = _modelNode(
      model,
      centerY: type.height / 2 + type.radius,
      scale: _zombieModelScales[type]!,
    );
    if (_quality.animateNodes) {
      final walk = _walkClips(model, startAt: _random.nextDouble());
      for (final clip in walk) {
        clip.play();
      }
      // The flinch: a clip that stays idle until the zombie is hit.
      for (final animation in model.parsedAnimations) {
        if (animation.name != 'hit') continue;
        final hit = model.createAnimationClip(animation)
          ..weight = 0
          // Fit the clip into the simulation's reaction time.
          ..playbackTimeScale = animation.endTime / Zombie.hitReaction;
        node.addComponent(_ZombieAnimator(zombie, walk: walk, hit: hit));
      }
    }
    return node;
  }

  /// Creates a looping clip for the `walk` animation stored inside the .glb
  /// (the bones' keyframes, made in Blender), paused. The engine advances
  /// playing clips every frame; nothing here moves a limb. [startAt] (0 to 1)
  /// is how far into the cycle it starts.
  List<AnimationClip> _walkClips(Node model, {double startAt = 0}) {
    return [
      for (final animation in model.parsedAnimations)
        if (animation.name == 'walk')
          model.createAnimationClip(animation)
            ..loop = true
            ..playbackTime = startAt * animation.endTime,
    ];
  }

  /// Dims the default ambient light and adds a thin dark fog, so the sun and
  /// the player's light do most of the lighting and the arena edges fade out.
  void _setAtmosphere(Scene scene) {
    scene
      // Image-based lighting is the ambient term: lower means darker shadows.
      ..environmentIntensity = 0.5
      // ACES gives a filmic roll-off for bright highlights.
      ..toneMapping = ToneMappingMode.aces;
    scene.fog
      ..enabled = true
      ..mode = FogMode.exponential
      ..color = Vector3(0.04, 0.05, 0.07)
      ..density = 0.012;
  }

  /// A physically based material for a non-metal.
  ///
  /// `metallicFactor` defaults to 1.0 (a mirror-like metal), which looks black
  /// without an environment to reflect. Set it to 0 for plastic, wood or skin.
  /// `roughnessFactor` blurs highlights: 0 is glossy, 1 is matte.
  PhysicallyBasedMaterial _lit(
    Vector4 color, {
    double roughness = 0.6,
    Vector4? emissive,
  }) {
    final material = PhysicallyBasedMaterial()
      ..baseColorFactor = color
      ..metallicFactor = 0
      ..roughnessFactor = roughness;
    if (emissive != null) material.emissiveFactor = emissive;
    return material;
  }

  /// A node that draws [geometry] with [material].
  Node _shape(Geometry geometry, Material material) {
    return Node(mesh: Mesh(geometry, material));
  }

  /// The ground: a flat [PlaneGeometry] lying in the XZ plane at y = 0.
  Node _ground() {
    return _shape(
      PlaneGeometry(width: arenaSize, depth: arenaSize),
      _lit(Vector4(0.25, 0.3, 0.25, 1), roughness: 0.95),
    );
  }

  /// Called by the engine once per frame, before it draws.
  void _onTick(Duration elapsed, double deltaSeconds) {
    // 1. Advance the game rules. 2. Copy the new state onto the scene nodes.
    widget.bindings.onTick(deltaSeconds);
    final simulation = widget.bindings.simulation;
    final node = _playerNode;
    if (node != null) syncPlayerNode(node, simulation.player);
    _animatePlayer(simulation.player);
    _projectileNodes?.sync(simulation.projectiles);
    _zombieNodes?.sync(simulation.zombies);
  }

  /// Plays the soldier's walk only while the player is actually moving.
  void _animatePlayer(Player player) {
    if (!_quality.animateNodes) return;
    final moved = player.x != _lastPlayerX || player.z != _lastPlayerZ;
    _lastPlayerX = player.x;
    _lastPlayerZ = player.z;
    for (final clip in _playerWalk) {
      moved ? clip.play() : clip.pause();
    }
  }

  @override
  void dispose() {
    _scene?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) return widget.bindings.onError(context, error);
    final scene = _scene;
    if (scene == null) return const SizedBox.expand();

    // Phones draw fewer pixels and frames than a desktop (see RenderQuality).
    final quality = _quality;
    return SceneView(
      scene,
      camera: widget.bindings.camera,
      pixelRatio: quality.pixelRatioFor(View.of(context).devicePixelRatio),
      maxFrameRate: quality.maxFrameRate,
      onTick: _onTick,
      errorBuilder: (context, error, retry) =>
          widget.bindings.onError(context, error),
    );
  }
}

/// Plays a zombie's flinch when it is hit, blended over its walk.
///
/// A component belongs to a node and the engine calls [update] on it every
/// frame, before it advances the node's animations, so the clips' weights set
/// here are the ones that frame uses.
class _ZombieAnimator extends Component {
  new(this.zombie, {required this.walk, required this.hit});

  final Zombie zombie;
  final List<AnimationClip> walk;
  final AnimationClip hit;

  /// The reaction time left on the previous frame: a bigger value now means a
  /// new hit, which restarts the flinch even while one is playing.
  double _lastTimer = 0;

  @override
  void update(double deltaSeconds) {
    final timer = zombie.hitTimer;
    if (timer > _lastTimer) hit.replay();
    _lastTimer = timer;

    final flinch = hitBlendFor(timer);
    hit.weight = flinch;
    for (final clip in walk) {
      clip.weight = 1 - flinch;
    }
  }
}
