part of 'settings_cubit.dart';

@freezed
abstract class SettingsState with _$SettingsState {
  const factory SettingsState({
    @Default(SettingsModel()) SettingsModel settings,
  }) = _SettingsState;

  const SettingsState._();

  ThemeMode get themeMode => settings.appThemeMode.themeMode;

  /// `null` follows the device language. The stored tag keeps the script and
  /// the region (`tr`, `pt-BR`, `zh-Hant-TW`).
  Locale? get locale {
    final subtags = settings.languageTag?.split('-');
    if (subtags == null) return null;
    final rest = subtags.skip(1);
    return Locale.fromSubtags(
      languageCode: subtags.first,
      scriptCode: rest.where((subtag) => subtag.length == 4).firstOrNull,
      countryCode: rest.where((subtag) => subtag.length != 4).firstOrNull,
    );
  }
}
