import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Tracks which movement keys are held and turns them into a direction.
///
/// WASD and the arrow keys both work. Screen up is +Z and screen right is +X.
class KeyboardMovement {
  static final Set<LogicalKeyboardKey> _left = {
    LogicalKeyboardKey.keyA,
    LogicalKeyboardKey.arrowLeft,
  };
  static final Set<LogicalKeyboardKey> _right = {
    LogicalKeyboardKey.keyD,
    LogicalKeyboardKey.arrowRight,
  };
  static final Set<LogicalKeyboardKey> _up = {
    LogicalKeyboardKey.keyW,
    LogicalKeyboardKey.arrowUp,
  };
  static final Set<LogicalKeyboardKey> _down = {
    LogicalKeyboardKey.keyS,
    LogicalKeyboardKey.arrowDown,
  };

  final Set<LogicalKeyboardKey> _held = {};

  /// Records [event]. Returns true when it was a movement key.
  bool handle(KeyEvent event) {
    final key = event.logicalKey;
    if (![..._left, ..._right, ..._up, ..._down].contains(key)) return false;
    if (event is KeyUpEvent) {
      _held.remove(key);
    } else {
      _held.add(key);
    }
    return true;
  }

  /// Forgets every held key. A key-up is never delivered if focus or the
  /// window is lost while a key is down, which would leave it "stuck".
  void clear() => _held.clear();

  /// -1 (left), 0 or 1 (right).
  double get x => _axis(_right) - _axis(_left);

  /// -1 (down), 0 or 1 (up).
  double get z => _axis(_up) - _axis(_down);

  double _axis(Set<LogicalKeyboardKey> keys) =>
      keys.any(_held.contains) ? 1 : 0;
}

/// Feeds key events into a [KeyboardMovement] and clears it when focus or the
/// app is lost.
class KeyboardInput extends StatefulWidget {
  const new({
    required this.movement,
    required this.focusNode,
    required this.child,
    super.key,
  });

  final KeyboardMovement movement;

  /// Owned by the caller, so it can take focus back after an overlay closes.
  final FocusNode focusNode;
  final Widget child;

  @override
  State<KeyboardInput> createState() => _KeyboardInputState();
}

class _KeyboardInputState extends State<KeyboardInput> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Alt-Tab or backgrounding moves the app to `inactive` first.
    _lifecycle = AppLifecycleListener(onInactive: widget.movement.clear);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: widget.focusNode,
      autofocus: true,
      onKeyEvent: (node, event) => widget.movement.handle(event)
          ? KeyEventResult.handled
          : KeyEventResult.ignored,
      onFocusChange: (hasFocus) {
        if (!hasFocus) widget.movement.clear();
      },
      child: widget.child,
    );
  }
}
