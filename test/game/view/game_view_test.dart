import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/view/game_view.dart';
import 'package:zombie_shooter/game/view/gpu_unavailable_view.dart';

import '../../helpers/helpers.dart';

void main() {
  group('GameView', () {
    testWidgets('renders the injected scene widget', (tester) async {
      await tester.pumpApp(
        GameView(sceneBuilder: (context, onError) => const Text('fake scene')),
      );
      expect(find.text('fake scene'), findsOneWidget);
      expect(find.byType(GpuUnavailableView), findsNothing);
    });

    testWidgets('renders the localized fallback when the scene fails', (
      tester,
    ) async {
      await tester.pumpApp(
        GameView(
          sceneBuilder: (context, onError) =>
              onError(context, StateError('no gpu')),
        ),
      );
      expect(find.byType(GpuUnavailableView), findsOneWidget);
      expect(find.textContaining('3D engine could not start'), findsOneWidget);
    });
  });
}
