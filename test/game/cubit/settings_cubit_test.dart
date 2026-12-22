import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/cubit/cubit.dart';

void main() {
  group('SettingsCubit', () {
    test('starts with the shadows it is given', () {
      expect(SettingsCubit(shadows: false).state.shadows, isFalse);
      expect(SettingsCubit(shadows: true).state.shadows, isTrue);
    });

    blocTest<SettingsCubit, SettingsState>(
      'turns the shadows on and off',
      build: () => SettingsCubit(shadows: false),
      act: (cubit) => cubit
        ..setShadows(enabled: true)
        ..setShadows(enabled: false),
      expect: () => const [
        SettingsState(shadows: true),
        SettingsState(shadows: false),
      ],
    );

    test('ignores changes after it is closed', () async {
      final cubit = SettingsCubit(shadows: false);
      await cubit.close();
      cubit.setShadows(enabled: true);
      expect(cubit.state.shadows, isFalse);
    });
  });
}
