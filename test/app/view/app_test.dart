import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/app/app.dart';
import 'package:zombie_shooter/game/view/game_page.dart';

void main() {
  group('App', () {
    testWidgets('renders GamePage with the injected scene', (tester) async {
      await tester.pumpWidget(
        App(sceneBuilder: (context, bindings) => const Text('fake scene')),
      );
      expect(find.byType(GamePage), findsOneWidget);
      expect(find.text('fake scene'), findsOneWidget);
    });
  });
}
