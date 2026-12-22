import 'package:bloc/bloc.dart';
import 'package:zombie_shooter/game/cubit/settings_state.dart';

/// Holds what the player chose in the menu. It lives above the screens, so a
/// choice lasts from one run to the next while the app is open.
class SettingsCubit extends Cubit<SettingsState> {
  /// `shadows` is the value to start with, which depends on the device.
  new({required bool shadows}) : super(SettingsState(shadows: shadows));

  /// Turns the sun's shadows on or off, from the next run.
  void setShadows({required bool enabled}) {
    if (isClosed) return;
    emit(SettingsState(shadows: enabled));
  }
}
