import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// The math of a floating on-screen joystick.
///
/// The stick appears where the finger first lands ([begin]) and measures how
/// far the finger has dragged from there ([update]). Screen right is +X and
/// screen up is +Z.
class StickMovement {
  /// How far the finger can drag, in logical pixels, for full speed.
  static const maxRadius = 56.0;

  Offset _origin = Offset.zero;
  Offset _offset = Offset.zero;
  bool _active = false;

  bool get isActive => _active;

  /// Where the finger landed.
  Offset get origin => _origin;

  /// Where the knob is drawn: the finger position limited to [maxRadius].
  Offset get knob => _origin + _offset;

  /// Left (-1) to right (1), scaled by how far the stick is pushed.
  double get x => _offset.dx / maxRadius;

  /// Down (-1) to up (1). Screen Y grows downward, so it is flipped.
  double get z => -_offset.dy / maxRadius;

  void begin(Offset position) {
    _active = true;
    _origin = position;
    _offset = Offset.zero;
  }

  void update(Offset position) {
    if (!_active) return;
    final raw = position - _origin;
    final distance = raw.distance;
    _offset = distance > maxRadius ? raw * (maxRadius / distance) : raw;
  }

  void end() {
    _active = false;
    _offset = Offset.zero;
  }
}

/// Shows a floating joystick under a touch and feeds it into [stick].
///
/// Only touch pointers drive it. A mouse never shows the stick, so there is no
/// "touch mode" to track: the pointer kind of each event decides.
class VirtualStick extends StatefulWidget {
  const new({
    required this.stick,
    required this.onTap,
    required this.child,
    this.visible = true,
    super.key,
  });

  /// Whether the stick is drawn. Without it only [onTap] is of use.
  final bool visible;

  final StickMovement stick;

  /// Called with the finger's position when a touch is a quick tap rather than
  /// a drag. The game uses it to walk to that spot, an alternative to dragging.
  final ValueChanged<Offset> onTap;
  final Widget child;

  @override
  State<VirtualStick> createState() => _VirtualStickState();
}

class _VirtualStickState extends State<VirtualStick> {
  int? _pointer;
  Timer? _longPress;
  bool _dragged = false;
  bool _tooLong = false;

  void _down(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.touch || _pointer != null) return;
    _pointer = event.pointer;
    _dragged = false;
    _tooLong = false;
    _longPress = Timer(kLongPressTimeout, () => _tooLong = true);
    setState(() => widget.stick.begin(event.localPosition));
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    if ((event.localPosition - widget.stick.origin).distance > kTouchSlop) {
      _dragged = true;
    }
    setState(() => widget.stick.update(event.localPosition));
  }

  void _up(PointerUpEvent event) {
    final isTap = event.pointer == _pointer && !_dragged && !_tooLong;
    _release(event);
    if (isTap) widget.onTap(event.localPosition);
  }

  void _release(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _longPress?.cancel();
    setState(widget.stick.end);
  }

  @override
  void dispose() {
    _longPress?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stick = widget.stick;
    final color = Theme.of(context).colorScheme.primary;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _release,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (widget.visible && stick.isActive) ...[
            _circle(stick.origin, StickMovement.maxRadius, color, 0.25),
            _circle(stick.knob, StickMovement.maxRadius / 2, color, 0.6),
          ],
        ],
      ),
    );
  }

  Widget _circle(Offset center, double radius, Color color, double opacity) {
    return Positioned(
      left: center.dx - radius,
      top: center.dy - radius,
      width: radius * 2,
      height: radius * 2,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: opacity),
          ),
        ),
      ),
    );
  }
}
