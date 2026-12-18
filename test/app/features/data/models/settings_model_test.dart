import 'package:app_architecture/app/features/data/enums/app_theme_mode_enum.dart';
import 'package:app_architecture/app/features/data/models/settings_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SettingsModel', () {
    test('toMap / fromMap round trip preserves equality', () {
      const settings = SettingsModel(
        appThemeMode: AppThemeMode.dark,
        languageTag: 'tr',
      );
      expect(SettingsModel.fromMap(settings.toMap()), settings);
    });

    test('fromMap falls back to defaults for missing or unknown values', () {
      final settings = SettingsModel.fromMap(const {'appThemeMode': 'sepia'});
      expect(settings, const SettingsModel());
    });
  });
}
