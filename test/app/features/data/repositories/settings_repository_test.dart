import 'package:app_architecture/app/features/data/enums/app_theme_mode_enum.dart';
import 'package:app_architecture/app/features/data/models/settings_model.dart';
import 'package:app_architecture/app/features/data/repositories/settings_repository.dart';
import 'package:app_architecture/core/cache/cache.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/fake_cache_strategy.dart';

void main() {
  late SettingsRepository repository;

  setUp(() {
    repository = SettingsRepositoryImpl(
      cacheManager: CacheManager(strategy: FakeCacheStrategy()),
    );
  });

  group('SettingsRepository', () {
    test('returns default settings when nothing is cached', () {
      expect(repository.getSettings().data, const SettingsModel());
    });

    test('returns the settings that were saved', () async {
      const settings = SettingsModel(appThemeMode: AppThemeMode.dark);

      final result = await repository.saveSettings(settings);

      expect(result.success, true);
      expect(repository.getSettings().data, settings);
    });
  });
}
