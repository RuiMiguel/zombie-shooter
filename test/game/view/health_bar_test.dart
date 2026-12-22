import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/view/health_bar.dart';

void main() {
  group('HealthBar', () {
    Future<void> pumpBar(
      WidgetTester tester,
      int health, {
      bool still = false,
    }) {
      return tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox(
                width: 200,
                child: HealthBar(
                  health: health,
                  maxHealth: 100,
                  label: 'Health: $health',
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('paints at every level and drains over time', (tester) async {
      await pumpBar(tester, 100);
      for (final health in [60, 30, 2, 0]) {
        await pumpBar(tester, health);
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.hasRunningAnimations, isTrue);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('jumps when animations are off', (tester) async {
      await pumpBar(tester, 100, still: true);
      await pumpBar(tester, 40, still: true);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('tells a screen reader the number', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpBar(tester, 70);
      expect(find.bySemanticsLabel('Health: 70'), findsOneWidget);
      handle.dispose();
    });
  });
}
