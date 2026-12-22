import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside a localized [MaterialApp], with a [GameCubit]
  /// and a [SettingsCubit] above it. Pass [gameCubit] (for example a
  /// `MockCubit`) or [settingsCubit] to control state.
  Future<void> pumpApp(
    Widget widget, {
    GameCubit? gameCubit,
    SettingsCubit? settingsCubit,
  }) {
    final app = MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: widget,
    );
    return pumpWidget(
      MultiBlocProvider(
        providers: [
          if (gameCubit == null)
            BlocProvider(create: (_) => GameCubit())
          else
            BlocProvider.value(value: gameCubit),
          if (settingsCubit == null)
            BlocProvider(create: (_) => SettingsCubit(shadows: true))
          else
            BlocProvider.value(value: settingsCubit),
        ],
        child: app,
      ),
    );
  }
}
