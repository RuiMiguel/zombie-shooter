import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/view/gpu_unavailable_view.dart';

/// Builds the widget shown when the 3D engine fails to start.
typedef GpuErrorBuilder = Widget Function(BuildContext context, Object error);

/// Builds the widget that renders the 3D scene.
///
/// A scene cannot render under `flutter test` (it needs a GPU), so [GameView]
/// receives the scene widget as a parameter. The app passes the real one; tests
/// pass a fake. The builder calls `onError` when the engine fails to start.
typedef SceneWidgetBuilder =
    Widget Function(BuildContext context, GpuErrorBuilder onError);

class GameView extends StatelessWidget {
  const new({required this.sceneBuilder, super.key});

  final SceneWidgetBuilder sceneBuilder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: sceneBuilder(
          context,
          (context, error) => const GpuUnavailableView(),
        ),
      ),
    );
  }
}
