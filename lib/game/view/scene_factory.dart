// coverage:ignore-file
// ignore_for_file: avoid_redundant_argument_values
// (Defaults are spelled out on purpose: this sample teaches the engine's API.)
// This is the only file that builds a real `SceneView`, which needs a GPU and
// cannot run under `flutter test`.
import 'dart:async';
import 'dart:math' as math;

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
  /// Body color of each zombie type that is a capsule (the fast one).
  static final Map<ZombieType, Vector4> _zombieColors = {
    ZombieType.fast: Vector4(0.95, 0.55, 0.1, 1),
  };

  /// Zombie types that are models made outside the game (see tools/models).
  /// The others are capsules.
  static const Map<ZombieType, String> _zombieModelPaths = {
    ZombieType.basic: 'assets/models/zombie.glb',
    ZombieType.brute: 'assets/models/brute.glb',
  };

  /// How much each model is scaled so it fills its collision circle: the
  /// basic zombie is 1.6 m tall, the brute 1.75 m but much wider.
  static const Map<ZombieType, double> _zombieModelScales = {
    ZombieType.basic: 1.2,
    ZombieType.brute: 1.5,
  };

  final math.Random _random = math.Random();

  Scene? _scene;
  Node? _playerNode;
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
      final player = _shape(
        CapsuleGeometry(radius: Player.radius, height: playerCapsuleHeight),
        _lit(Vector4(0.2, 0.4, 0.9, 1), roughness: 0.35),
      );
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
      // Zombies without a model are capsules: one shared mesh per type, one
      // node each.
      final zombieMeshes = {
        for (final type in ZombieType.values)
          if (!_zombieModelPaths.containsKey(type))
            type: Mesh(
              CapsuleGeometry(radius: type.radius, height: type.height),
              _lit(
                _zombieColors[type]!,
                roughness: 0.75,
                // A faint glow of the same hue keeps zombies readable in the
                // dark.
                emissive: _zombieColors[type]! * 0.15,
              ),
            ),
      };
      // The others are models. `loadScene` reads the converted .glb; `clone`
      // makes one copy per zombie, sharing its geometry and materials.
      final zombieModels = {
        for (final entry in _zombieModelPaths.entries)
          entry.key: await loadScene(entry.value),
      };
      final zombieNodes = ZombieNodes(
        create: (zombie) => switch (zombieModels[zombie.type]) {
          final model? => _modelNode(model.clone(), zombie.type),
          null => Node(mesh: zombieMeshes[zombie.type]),
        },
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
        _projectileNodes = projectileNodes;
        _zombieNodes = zombieNodes;
      });
    } on Object catch (error) {
      // Loading failed part way: release what the scene already holds.
      created?.dispose();
      if (mounted) setState(() => _error = error);
    }
  }

  /// Wraps [model] (feet at its origin) in a node placed like a capsule, so
  /// `syncZombieNode` can move and turn it like any other zombie.
  Node _modelNode(Node model, ZombieType type) {
    final centerY = type.height / 2 + type.radius;
    model
      ..position = Vector3(0, -centerY, 0)
      // The model's front ends up facing -Z in the scene, opposite to the
      // heading convention (0 looks along +Z), so turn it half a turn.
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), math.pi)
      ..scale = Vector3.all(_zombieModelScales[type]!);
    _playWalk(model);
    return Node()..add(model);
  }

  /// Starts the walk cycle that is stored inside the .glb (legs, arms and jaw
  /// keyframed in Blender). The engine advances it every frame; nothing here
  /// moves a limb. Each zombie starts at a random point of the cycle so they
  /// do not all step in unison.
  void _playWalk(Node model) {
    final walk = model.parsedAnimations.firstOrNull;
    if (walk == null) return;
    model.createAnimationClip(walk)
      ..loop = true
      ..playbackTime = _random.nextDouble() * walk.endTime
      ..play();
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
    _projectileNodes?.sync(simulation.projectiles);
    _zombieNodes?.sync(simulation.zombies);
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

    return SceneView(
      scene,
      camera: widget.bindings.camera,
      onTick: _onTick,
      errorBuilder: (context, error, retry) =>
          widget.bindings.onError(context, error),
    );
  }
}
