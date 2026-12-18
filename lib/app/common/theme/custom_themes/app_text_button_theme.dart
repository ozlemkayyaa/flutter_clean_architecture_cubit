import 'package:app_architecture/app/common/constants/app_radius.dart';
import 'package:material_ui/material_ui.dart';

final class AppTextButtonTheme {
  AppTextButtonTheme._();

  static TextButtonThemeData of(ColorScheme colorScheme) => TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: colorScheme.primary,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.small.circular,
      ),
    ),
  );
}
