import 'package:material_ui/material_ui.dart';

/// The colors of the game's screens: dried blood, rot and old bone.
abstract final class ZombieColors {
  static const background = Color(0xFF0B0D0A);
  static const panel = Color(0xE6141710);
  static const blood = Color(0xFFB3121B);
  static const freshBlood = Color(0xFFFF3B30);
  static const toxic = Color(0xFF9BE22D);
  static const bone = Color(0xFFEDE6D3);
}

/// The dark theme every screen uses.
ThemeData buildZombieTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: ZombieColors.blood,
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: ZombieColors.background,
  );
}
