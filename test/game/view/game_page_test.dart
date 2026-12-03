import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/view/game_over_view.dart';
import 'package:zombie_shooter/game/view/game_page.dart';
import 'package:zombie_shooter/game/view/game_view.dart';
import 'package:zombie_shooter/game/view/menu_view.dart';

import '../../helpers/helpers.dart';

void main() {
  group('GamePage', () {
    late GameCubit cubit;

    Future<void> pumpPage(WidgetTester tester) async {
      await tester.pumpApp(
        GamePage(sceneBuilder: (context, bindings) => const Text('fake scene')),
      );
      cubit = tester.element(find.byType(MenuView)).read<GameCubit>();
    }

    testWidgets('starts on the menu', (tester) async {
      await pumpPage(tester);
      expect(find.byType(MenuView), findsOneWidget);
      expect(find.byType(GameView), findsNothing);
    });

    testWidgets('Start shows the game', (tester) async {
      await pumpPage(tester);
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(find.byType(GameView), findsOneWidget);
      expect(find.text('fake scene'), findsOneWidget);
    });

    testWidgets('death shows game over, and restart builds a new game', (
      tester,
    ) async {
      await pumpPage(tester);
      cubit.start();
      await tester.pump();
      final first = tester.state(find.byType(GameView));

      cubit.playerDied();
      await tester.pump();
      expect(find.byType(GameOverView), findsOneWidget);
      expect(find.byType(GameView), findsNothing);

      cubit.start();
      await tester.pump();
      expect(find.byType(GameView), findsOneWidget);
      expect(tester.state(find.byType(GameView)), isNot(same(first)));
      expect(cubit.state.score, 0);
    });
  });
}
