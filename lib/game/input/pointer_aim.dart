import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Where the mouse is and whether its primary button is held.
///
/// Touch never changes this: touch aims with the joypad's shoot button.
class PointerAim {
  /// Last known mouse position, in the game view's coordinates.
  Offset? position;

  /// Whether the primary mouse button is down.
  bool isFiring = false;

  /// Forgets the button state. A button-up is lost when the app is
  /// interrupted while it is held.
  void release() => isFiring = false;
}

/// Tracks mouse movement and the primary button into [aim].
class PointerAimInput extends StatelessWidget {
  const new({required this.aim, required this.child, super.key});

  final PointerAim aim;
  final Widget child;

  bool _isMouse(PointerEvent event) => event.kind == PointerDeviceKind.mouse;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: (event) {
        if (_isMouse(event)) aim.position = event.localPosition;
      },
      onPointerDown: (event) {
        if (!_isMouse(event) || event.buttons & kPrimaryMouseButton == 0) {
          return;
        }
        aim
          ..position = event.localPosition
          ..isFiring = true;
      },
      onPointerMove: (event) {
        if (_isMouse(event)) aim.position = event.localPosition;
      },
      onPointerUp: (event) {
        if (_isMouse(event)) aim.release();
      },
      onPointerCancel: (event) {
        if (_isMouse(event)) aim.release();
      },
      child: child,
    );
  }
}
