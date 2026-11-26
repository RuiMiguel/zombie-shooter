import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

/// Shown when the engine cannot start, for example when Flutter GPU is not
/// enabled or the device has no usable GPU.
class GpuUnavailableView extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          context.l10n.gpuUnavailableMessage,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
