import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/input/trigger.dart';
import 'package:zombie_shooter/game/input/virtual_stick.dart';
import 'package:zombie_shooter/game/view/zombie_style.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

/// Touch controls: a movement stick on the left and a shoot button on the
/// right, dragged to aim. Both can be held at once.
class Joypad extends StatelessWidget {
  const new({required this.stick, required this.trigger, super.key});

  final StickMovement stick;
  final Trigger trigger;

  /// Height of the pad, without the system's bottom inset.
  static const height = 168.0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PadStick(stick: stick),
              ShootButton(trigger: trigger),
            ],
          ),
        ),
      ),
    );
  }
}

/// A joystick that stays in place: the push is measured from its center.
class PadStick extends StatefulWidget {
  const new({required this.stick, super.key});

  final StickMovement stick;

  static const size = 144.0;

  @override
  State<PadStick> createState() => _PadStickState();
}

class _PadStickState extends State<PadStick> {
  static const _center = Offset(PadStick.size / 2, PadStick.size / 2);
  static const _knob = 56.0;

  int? _pointer;

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    setState(() {
      widget.stick
        ..begin(_center)
        ..update(event.localPosition);
    });
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    setState(() => widget.stick.update(event.localPosition));
  }

  void _release(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    setState(widget.stick.end);
  }

  @override
  Widget build(BuildContext context) {
    final stick = widget.stick;
    final knob = stick.isActive ? stick.knob : _center;
    return Semantics(
      label: context.l10n.moveStickLabel,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _release,
        onPointerCancel: _release,
        child: SizedBox.square(
          dimension: PadStick.size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ZombieColors.panel,
              border: Border.all(
                color: ZombieColors.toxic.withValues(alpha: 0.6),
                width: 2,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: knob.dx - _knob / 2 - 2,
                  top: knob.dy - _knob / 2 - 2,
                  width: _knob,
                  height: _knob,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ZombieColors.toxic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fires while held down, the way it is dragged from where the finger landed.
class ShootButton extends StatefulWidget {
  const new({required this.trigger, super.key});

  final Trigger trigger;

  static const size = 112.0;

  @override
  State<ShootButton> createState() => _ShootButtonState();
}

class _ShootButtonState extends State<ShootButton> {
  /// Measures the drag, as the movement stick does.
  final _drag = StickMovement();
  int? _pointer;

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _drag.begin(event.localPosition);
    setState(widget.trigger.press);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    setState(() => _drag.update(event.localPosition));
    widget.trigger.aimAt(_drag.x, _drag.z);
  }

  void _release(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _drag.end();
    setState(widget.trigger.release);
  }

  @override
  Widget build(BuildContext context) {
    final pressed = _pointer != null;
    // The sight follows the finger.
    final offset = pressed ? _drag.knob - _drag.origin : Offset.zero;
    return Semantics(
      button: true,
      label: context.l10n.shootButton,
      // A screen reader's tap fires one shot, the way the player faces.
      onTap: () => widget.trigger
        ..press()
        ..release(),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _release,
        onPointerCancel: _release,
        child: SizedBox.square(
          dimension: ShootButton.size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: pressed ? ZombieColors.freshBlood : ZombieColors.blood,
              border: Border.all(color: ZombieColors.bone, width: 3),
              boxShadow: const [
                BoxShadow(color: ZombieColors.blood, blurRadius: 16),
              ],
            ),
            child: Transform.translate(
              offset: offset * 0.6,
              child: const Icon(
                Icons.gps_fixed,
                color: ZombieColors.bone,
                size: 52,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
