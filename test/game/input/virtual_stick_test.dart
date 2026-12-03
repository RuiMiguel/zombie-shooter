import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/input/virtual_stick.dart';

import '../../helpers/helpers.dart';

void main() {
  group('StickMovement', () {
    late StickMovement stick;

    setUp(() {
      stick = StickMovement();
    });

    test('is inactive and centered at first', () {
      expect(stick.isActive, isFalse);
      expect(stick.x, 0);
      expect(stick.z, 0);
    });

    test('begin activates the stick at the touch point', () {
      stick.begin(const Offset(100, 100));
      expect(stick.isActive, isTrue);
      expect(stick.origin, const Offset(100, 100));
      expect(stick.knob, const Offset(100, 100));
    });

    test('dragging right gives +X and dragging up gives +Z', () {
      stick
        ..begin(const Offset(100, 100))
        ..update(const Offset(128, 72)); // 28 right, 28 up
      expect(stick.x, closeTo(0.5, 1e-9));
      expect(stick.z, closeTo(0.5, 1e-9));
    });

    test('limits the push to length 1', () {
      stick
        ..begin(const Offset(100, 100))
        ..update(const Offset(1000, 100));
      expect(stick.x, closeTo(1, 1e-9));
      expect(stick.z, 0);
      expect(stick.knob.dx, closeTo(100 + StickMovement.maxRadius, 1e-9));
    });

    test('keeps a diagonal push at length 1', () {
      stick
        ..begin(Offset.zero)
        ..update(const Offset(500, -500));
      final length = math.sqrt(stick.x * stick.x + stick.z * stick.z);
      expect(length, closeTo(1, 1e-9));
    });

    test('ignores updates before begin', () {
      stick.update(const Offset(50, 50));
      expect(stick.x, 0);
      expect(stick.knob, Offset.zero);
    });

    test('end deactivates and recenters', () {
      stick
        ..begin(const Offset(100, 100))
        ..update(const Offset(150, 100))
        ..end();
      expect(stick.isActive, isFalse);
      expect(stick.x, 0);
    });
  });

  group('VirtualStick', () {
    late StickMovement stick;
    late List<Offset> taps;

    setUp(() {
      stick = StickMovement();
      taps = [];
    });

    Future<void> pumpStick(WidgetTester tester) {
      return tester.pumpApp(
        VirtualStick(
          stick: stick,
          onTap: taps.add,
          child: const SizedBox.expand(),
        ),
      );
    }

    DecoratedBox? circles(WidgetTester tester) =>
        tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)).firstOrNull;

    testWidgets('shows nothing until a touch lands', (tester) async {
      await pumpStick(tester);
      expect(circles(tester), isNull);
    });

    testWidgets('shows the stick and drives it for a touch', (tester) async {
      await pumpStick(tester);
      final gesture = await tester.startGesture(const Offset(200, 300));
      await tester.pump();
      expect(stick.isActive, isTrue);
      expect(find.byType(DecoratedBox), findsNWidgets(2));
      await gesture.moveBy(const Offset(0, -56));
      await tester.pump();
      expect(stick.z, closeTo(1, 1e-9));
      await gesture.up();
      await tester.pump();
      expect(stick.isActive, isFalse);
      expect(circles(tester), isNull);
    });

    testWidgets('ignores a mouse pointer', (tester) async {
      await pumpStick(tester);
      final gesture = await tester.startGesture(
        const Offset(200, 300),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      expect(stick.isActive, isFalse);
      await gesture.up();
    });

    testWidgets('follows only the first touch', (tester) async {
      await pumpStick(tester);
      final first = await tester.startGesture(const Offset(100, 300));
      final second = await tester.startGesture(
        const Offset(400, 300),
        pointer: 2,
      );
      await second.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(stick.origin, const Offset(100, 300));
      expect(stick.x, 0);
      await second.up();
      await tester.pump();
      expect(stick.isActive, isTrue);
      await first.up();
    });

    testWidgets('stops when the touch is cancelled', (tester) async {
      await pumpStick(tester);
      final gesture = await tester.startGesture(const Offset(200, 300));
      await gesture.cancel();
      await tester.pump();
      expect(stick.isActive, isFalse);
    });

    testWidgets('a quick touch without movement is a tap', (tester) async {
      await pumpStick(tester);
      await tester.tapAt(const Offset(120, 80));
      expect(taps, [const Offset(120, 80)]);
    });

    testWidgets('a drag is not a tap', (tester) async {
      await pumpStick(tester);
      final gesture = await tester.startGesture(const Offset(200, 300));
      await gesture.moveBy(const Offset(0, -40));
      await gesture.up();
      expect(taps, isEmpty);
    });

    testWidgets('a long press is not a tap', (tester) async {
      await pumpStick(tester);
      final gesture = await tester.startGesture(const Offset(200, 300));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await gesture.up();
      expect(taps, isEmpty);
    });

    testWidgets('a cancelled touch is not a tap', (tester) async {
      await pumpStick(tester);
      final gesture = await tester.startGesture(const Offset(200, 300));
      await gesture.cancel();
      expect(taps, isEmpty);
    });

    testWidgets('a second finger lifting is not a tap', (tester) async {
      await pumpStick(tester);
      final first = await tester.startGesture(const Offset(200, 300));
      final second = await tester.startGesture(const Offset(50, 50));
      await second.up();
      expect(taps, isEmpty);
      await first.up();
      expect(taps, hasLength(1));
    });
  });
}
