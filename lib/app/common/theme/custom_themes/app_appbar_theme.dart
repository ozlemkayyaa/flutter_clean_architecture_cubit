import 'package:app_architecture/app/common/constants/app_colors.dart';
import 'package:material_ui/material_ui.dart';

final class AppAppBarTheme {
  AppAppBarTheme._();

  static AppBarThemeData of(ColorScheme colorScheme) => AppBarThemeData(
    centerTitle: true,
    elevation: 0,
    scrolledUnderElevation: 0,
    backgroundColor: colorScheme.surface,
    foregroundColor: colorScheme.onSurface,
    surfaceTintColor: AppColors.transparent,
  );
}
