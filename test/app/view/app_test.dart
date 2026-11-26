import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/app/app.dart';

void main() {
  group('App', () {
    testWidgets('renders the localized title', (tester) async {
      await tester.pumpWidget(const App());
      expect(find.text('Zombie Shooter'), findsOneWidget);
    });
  });
}
