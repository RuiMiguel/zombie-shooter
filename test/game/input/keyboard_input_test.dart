import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/input/keyboard_input.dart';

import '../../helpers/helpers.dart';

void main() {
  group('KeyboardMovement', () {
    late KeyboardMovement movement;

    KeyEvent down(LogicalKeyboardKey key) => KeyDownEvent(
      physicalKey: PhysicalKeyboardKey.keyA,
      logicalKey: key,
      timeStamp: Duration.zero,
    );

    KeyEvent up(LogicalKeyboardKey key) => KeyUpEvent(
      physicalKey: PhysicalKeyboardKey.keyA,
      logicalKey: key,
      timeStamp: Duration.zero,
    );

    setUp(() {
      movement = KeyboardMovement();
    });

    test('starts with no direction', () {
      expect(movement.x, 0);
      expect(movement.z, 0);
    });

    test('maps WASD to screen directions', () {
      movement.handle(down(LogicalKeyboardKey.keyD));
      expect(movement.x, 1);
      movement
        ..handle(up(LogicalKeyboardKey.keyD))
        ..handle(down(LogicalKeyboardKey.keyA));
      expect(movement.x, -1);
      movement
        ..handle(up(LogicalKeyboardKey.keyA))
        ..handle(down(LogicalKeyboardKey.keyW));
      expect(movement.z, 1);
      movement
        ..handle(up(LogicalKeyboardKey.keyW))
        ..handle(down(LogicalKeyboardKey.keyS));
      expect(movement.z, -1);
    });

    test('maps the arrow keys the same way', () {
      movement
        ..handle(down(LogicalKeyboardKey.arrowRight))
        ..handle(down(LogicalKeyboardKey.arrowUp));
      expect(movement.x, 1);
      expect(movement.z, 1);
    });

    test('opposite keys cancel out', () {
      movement
        ..handle(down(LogicalKeyboardKey.keyA))
        ..handle(down(LogicalKeyboardKey.keyD));
      expect(movement.x, 0);
    });

    test('reports whether an event was a movement key', () {
      expect(movement.handle(down(LogicalKeyboardKey.keyW)), isTrue);
      expect(movement.handle(down(LogicalKeyboardKey.space)), isFalse);
    });

    test('clear forgets every held key', () {
      movement
        ..handle(down(LogicalKeyboardKey.keyD))
        ..handle(down(LogicalKeyboardKey.keyW))
        ..clear();
      expect(movement.x, 0);
      expect(movement.z, 0);
    });
  });

  group('KeyboardInput', () {
    late KeyboardMovement movement;
    late FocusNode focusNode;

    setUp(() {
      movement = KeyboardMovement();
      focusNode = FocusNode();
    });

    tearDown(() => focusNode.dispose());

    Future<void> pumpInput(WidgetTester tester) {
      return tester.pumpApp(
        KeyboardInput(
          movement: movement,
          focusNode: focusNode,
          child: const SizedBox.expand(),
        ),
      );
    }

    testWidgets('feeds key events into the movement', (tester) async {
      await pumpInput(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
      expect(movement.x, 1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
      expect(movement.x, 0);
    });

    testWidgets('ignores keys that are not movement keys', (tester) async {
      await pumpInput(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      expect(movement.x, 0);
      expect(movement.z, 0);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    });

    testWidgets('clears held keys when focus is lost', (tester) async {
      await pumpInput(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
      expect(movement.z, 1);
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump();
      expect(movement.z, 0);
    });

    testWidgets('clears held keys when the app becomes inactive', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
      expect(movement.z, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(movement.z, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('stops listening to the lifecycle once disposed', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.pumpWidget(const SizedBox());
      movement.handle(
        const KeyDownEvent(
          physicalKey: PhysicalKeyboardKey.keyW,
          logicalKey: LogicalKeyboardKey.keyW,
          timeStamp: Duration.zero,
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(movement.z, 1); // not cleared: the listener is gone
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  });
}
