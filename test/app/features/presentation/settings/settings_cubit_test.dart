import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/features/data/enums/app_theme_mode_enum.dart';
import 'package:app_architecture/app/features/data/models/settings_model.dart';
import 'package:app_architecture/app/features/presentation/settings/cubit/settings_cubit.dart';
import 'package:app_architecture/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/settings_fakes.dart';

void main() {
  group('SettingsCubit', () {
    test(
      'the constructor reads nothing; load applies saved settings',
      () async {
        final repository = FakeSettingsRepository(
          const SettingsModel(appThemeMode: AppThemeMode.dark),
        );
        final cubit = SettingsCubit(settingsRepository: repository);
        expect(repository.getCalls, 0);
        expect(cubit.state.themeMode, ThemeMode.system);

        cubit.load();

        expect(cubit.state.themeMode, ThemeMode.dark);
        await cubit.close();
      },
    );

    test('selectThemeMode updates the state and persists it', () async {
      final repository = FakeSettingsRepository();
      final cubit = SettingsCubit(settingsRepository: repository);

      final error = await cubit.selectThemeMode(AppThemeMode.light);

      expect(error, isNull);
      expect(cubit.state.themeMode, ThemeMode.light);
      expect(repository.saved.appThemeMode, AppThemeMode.light);
      await cubit.close();
    });

    test('a failed save keeps the choice and returns the code', () async {
      final repository = FakeSettingsRepository()
        ..saveResult = ErrorResult(
          message: 'disk full',
          errorCode: AppErrorCode.cacheWrite.value,
        );
      final cubit = SettingsCubit(settingsRepository: repository);

      final error = await cubit.selectThemeMode(AppThemeMode.dark);

      expect(error, AppErrorCode.cacheWrite);
      expect(cubit.state.themeMode, ThemeMode.dark);
      await cubit.close();
    });

    test('selectLanguage persists the tag; null follows the device', () async {
      final repository = FakeSettingsRepository();
      final cubit = SettingsCubit(settingsRepository: repository);

      await cubit.selectLanguage(const Locale('tr'));

      expect(cubit.state.locale, const Locale('tr'));
      expect(repository.saved.languageTag, 'tr');

      await cubit.selectLanguage(null);

      expect(cubit.state.locale, isNull);
      expect(repository.saved.languageTag, isNull);
      await cubit.close();
    });

    test('a regional language keeps its script and region', () async {
      const locales = [
        Locale('pt', 'BR'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'TW',
        ),
      ];
      final repository = FakeSettingsRepository();
      final cubit = SettingsCubit(settingsRepository: repository);

      for (final locale in locales) {
        await cubit.selectLanguage(locale);

        expect(repository.saved.languageTag, locale.toLanguageTag());
        expect(cubit.state.locale, locale);
      }
      await cubit.close();
    });
  });
}
