import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/game/view/game_page.dart';
import 'package:zombie_shooter/game/view/game_view.dart';

import '../../helpers/helpers.dart';

void main() {
  group('GamePage', () {
    testWidgets('provides a GameCubit to its GameView', (tester) async {
      await tester.pumpApp(
        GamePage(sceneBuilder: (context, bindings) => const Text('fake scene')),
      );
      final context = tester.element(find.byType(GameView));
      expect(context.read<GameCubit>().state.status, GameStatus.menu);
    });
  });
}
