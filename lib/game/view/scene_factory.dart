// coverage:ignore-file
// This is the only file that builds a real `SceneView`, which needs a GPU and
// cannot run under `flutter test`.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/view/arena.dart';
import 'package:zombie_shooter/game/view/game_view.dart';
import 'package:zombie_shooter/game/view/spinning_cube.dart';

/// The real [SceneWidgetBuilder]: a [SceneView] showing a lit arena.
Widget buildGameScene(BuildContext context, GpuErrorBuilder onError) {
  return _ArenaScene(onError: onError);
}

class _ArenaScene extends StatefulWidget {
  const new({required this.onError});

  final GpuErrorBuilder onError;

  @override
  State<_ArenaScene> createState() => _ArenaSceneState();
}

class _ArenaSceneState extends State<_ArenaScene> {
  final _spin = SpinningCube();
  final PerspectiveCamera _camera = buildArenaCamera();
  Scene? _scene;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final scene = Scene();
      // Geometry and materials use the engine's shader bundle, so wait for the
      // shared static resources before creating them.
      await Scene.initializeStaticResources();
      scene
        // A scene can hold one light directly. It lights every lit material.
        ..directionalLight = buildArenaLight()
        ..add(_ground())
        // Three lit shapes (PhysicallyBasedMaterial) and, on the right, one
        // unlit sphere with the same color as the lit sphere for comparison.
        ..add(
          _shape(
            CuboidGeometry(Vector3(2, 2, 2)),
            _lit(Vector4(0.85, 0.2, 0.2, 1)),
            Vector3(-6, 1, 0),
          )..addComponent(_spin),
        )
        ..add(
          _shape(
            SphereGeometry(radius: 1),
            _lit(Vector4(0.2, 0.4, 0.9, 1)),
            Vector3(-2, 1, 0),
          ),
        )
        ..add(
          _shape(
            // Total height is `height + 2 * radius`, so this stands 3.2 tall.
            CapsuleGeometry(radius: 0.8, height: 1.6),
            _lit(Vector4(0.95, 0.8, 0.2, 1)),
            Vector3(2, 1.6, 4),
          ),
        )
        ..add(
          _shape(
            SphereGeometry(radius: 1),
            // Unlit: a flat color, ignoring the light. Compare it to the blue
            // lit sphere, which shades from bright to dark across its surface.
            UnlitMaterial()..baseColorFactor = Vector4(0.2, 0.4, 0.9, 1),
            Vector3(6, 1, 0),
          ),
        );
      if (!mounted) {
        scene.dispose();
        return;
      }
      setState(() => _scene = scene);
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  /// A physically based material for a non-metal.
  ///
  /// `metallicFactor` defaults to 1.0 (a mirror-like metal), which looks black
  /// without an environment to reflect. Set it to 0 for plastic, wood or skin.
  /// `roughnessFactor` blurs highlights: 0 is glossy, 1 is matte.
  PhysicallyBasedMaterial _lit(Vector4 color) {
    return PhysicallyBasedMaterial()
      ..baseColorFactor = color
      ..metallicFactor = 0
      ..roughnessFactor = 0.6;
  }

  /// A node at [position] that draws [geometry] with [material].
  Node _shape(Geometry geometry, Material material, Vector3 position) {
    // Assign through the setter: the `position` getter returns a copy.
    return Node(mesh: Mesh(geometry, material))..position = position;
  }

  /// The ground: a flat [PlaneGeometry] lying in the XZ plane at y = 0.
  Node _ground() {
    return _shape(
      PlaneGeometry(width: arenaSize, depth: arenaSize),
      _lit(Vector4(0.25, 0.3, 0.25, 1)),
      Vector3.zero(),
    );
  }

  @override
  void dispose() {
    _scene?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) return widget.onError(context, error);
    final scene = _scene;
    if (scene == null) return const SizedBox.expand();

    // Respect the OS "reduce motion" setting by not running the spin component.
    _spin.enabled = !MediaQuery.disableAnimationsOf(context);

    return SceneView(
      scene,
      camera: _camera,
      errorBuilder: (context, error, retry) => widget.onError(context, error),
    );
  }
}
