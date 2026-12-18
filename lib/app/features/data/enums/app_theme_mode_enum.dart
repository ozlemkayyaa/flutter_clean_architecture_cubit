import 'package:app_architecture/app/common/gen/app_localizations.dart';
import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:material_ui/material_ui.dart';

enum AppThemeMode {
  system('system'),
  light('light'),
  dark('dark');

  AppThemeMode(this.value);

  final String value;

  static AppThemeMode? fromValue(String? value) {
    for (final mode in AppThemeMode.values) {
      if (mode.value == value) return mode;
    }
    return null;
  }
}

extension AppThemeModeX on AppThemeMode {
  ThemeMode get themeMode => switch (this) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };

  String label(AppLocalizations l10n) => switch (this) {
    AppThemeMode.system => l10n.themeModeSystem,
    AppThemeMode.light => l10n.themeModeLight,
    AppThemeMode.dark => l10n.themeModeDark,
  };

  SvgGenImage get icon => switch (this) {
    AppThemeMode.system => Assets.icons.contrast,
    AppThemeMode.light => Assets.icons.sun,
    AppThemeMode.dark => Assets.icons.moon,
  };
}
