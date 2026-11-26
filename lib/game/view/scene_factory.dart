// coverage:ignore-file
// This is the only file that builds a real `SceneView`, which needs a GPU and
// cannot run under `flutter test`.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zombie_shooter/game/view/game_view.dart';
import 'package:zombie_shooter/game/view/spinning_cube.dart';

/// The real [SceneWidgetBuilder]: a [SceneView] showing a spinning cube.
Widget buildGameScene(BuildContext context, GpuErrorBuilder onError) {
  return _SpinningCubeScene(onError: onError);
}

class _SpinningCubeScene extends StatefulWidget {
  const new({required this.onError});

  final GpuErrorBuilder onError;

  @override
  State<_SpinningCubeScene> createState() => _SpinningCubeSceneState();
}

class _SpinningCubeSceneState extends State<_SpinningCubeScene> {
  final _spin = SpinningCube();
  final _camera = PerspectiveCamera(position: Vector3(2, 2, -4));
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
      final cube = Node(
        mesh: Mesh(
          // debugColors gives each corner its own color, so an unlit cube still
          // shows its shape as it spins.
          CuboidGeometry(Vector3(1, 1, 1), debugColors: true),
          UnlitMaterial(),
        ),
      )..addComponent(_spin);
      scene.add(cube);
      if (!mounted) {
        scene.dispose();
        return;
      }
      setState(() => _scene = scene);
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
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
