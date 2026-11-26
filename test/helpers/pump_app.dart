import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside a localized [MaterialApp], with a [GameCubit]
  /// above it. Pass [gameCubit] (for example a `MockCubit`) to control state.
  Future<void> pumpApp(Widget widget, {GameCubit? gameCubit}) {
    final app = MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: widget,
    );
    return pumpWidget(
      gameCubit == null
          ? BlocProvider(create: (_) => GameCubit(), child: app)
          : BlocProvider.value(value: gameCubit, child: app),
    );
  }
}
