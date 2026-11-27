import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/input/pointer_aim.dart';

import '../../helpers/helpers.dart';

void main() {
  group('PointerAim', () {
    test('starts idle', () {
      final aim = PointerAim();
      expect(aim.position, isNull);
      expect(aim.isFiring, isFalse);
    });

    test('release stops firing', () {
      final aim = PointerAim()
        ..isFiring = true
        ..release();
      expect(aim.isFiring, isFalse);
    });
  });

  group('PointerAimInput', () {
    late PointerAim aim;

    setUp(() {
      aim = PointerAim();
    });

    Future<void> pumpAim(WidgetTester tester) {
      return tester.pumpApp(
        PointerAimInput(aim: aim, child: const SizedBox.expand()),
      );
    }

    Future<TestGesture> mouse(WidgetTester tester) async {
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: const Offset(10, 10));
      addTearDown(gesture.removePointer);
      return gesture;
    }

    testWidgets('tracks the mouse position on hover', (tester) async {
      await pumpAim(tester);
      final gesture = await mouse(tester);
      await gesture.moveTo(const Offset(120, 80));
      expect(aim.position, const Offset(120, 80));
      expect(aim.isFiring, isFalse);
    });

    testWidgets('fires while the primary button is held', (tester) async {
      await pumpAim(tester);
      final gesture = await mouse(tester);
      await gesture.down(const Offset(50, 60));
      expect(aim.isFiring, isTrue);
      expect(aim.position, const Offset(50, 60));
      await gesture.moveTo(const Offset(70, 90));
      expect(aim.position, const Offset(70, 90));
      expect(aim.isFiring, isTrue);
      await gesture.up();
      expect(aim.isFiring, isFalse);
    });

    testWidgets('stops firing when the pointer is cancelled', (tester) async {
      await pumpAim(tester);
      final gesture = await mouse(tester);
      await gesture.down(const Offset(50, 60));
      await gesture.cancel();
      expect(aim.isFiring, isFalse);
    });

    testWidgets('ignores a non-primary mouse button', (tester) async {
      await pumpAim(tester);
      final gesture = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await gesture.down(const Offset(50, 60));
      expect(aim.isFiring, isFalse);
      await gesture.up();
    });

    testWidgets('ignores touch', (tester) async {
      await pumpAim(tester);
      final gesture = await tester.startGesture(const Offset(50, 60));
      await gesture.moveBy(const Offset(10, 10));
      expect(aim.isFiring, isFalse);
      expect(aim.position, isNull);
      await gesture.up();
    });
  });
}
