import 'package:app_architecture/app/common/constants/app_padding.dart';
import 'package:material_ui/material_ui.dart';

final class AppListTileTheme {
  AppListTileTheme._();

  static ListTileThemeData of(ColorScheme colorScheme) => ListTileThemeData(
    contentPadding: AppPadding.large.horizontal,
    iconColor: colorScheme.onSurfaceVariant,
    textColor: colorScheme.onSurface,
  );
}
