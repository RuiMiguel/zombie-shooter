import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/view/fps_counter.dart';
import 'package:zombie_shooter/game/view/zombie_style.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

/// The frame rate, as a debugging aid apart from the HUD.
///
/// It rebuilds on its own, twice a second.
class FpsOverlay extends StatelessWidget {
  const new({required this.counter, super.key});

  final FpsCounter counter;

  @override
  Widget build(BuildContext context) {
    // Not part of what a screen reader should read out.
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ColoredBox(
          color: Colors.black54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: ValueListenableBuilder<int>(
              valueListenable: counter.fps,
              builder: (context, fps, _) => Text(
                context.l10n.fpsLabel(fps),
                style: const TextStyle(
                  color: ZombieColors.toxic,
                  fontFamily: 'monospace',
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
