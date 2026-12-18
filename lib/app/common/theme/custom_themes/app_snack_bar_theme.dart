import 'package:app_architecture/app/common/constants/app_radius.dart';
import 'package:material_ui/material_ui.dart';

final class AppSnackBarTheme {
  AppSnackBarTheme._();

  static SnackBarThemeData of(ColorScheme colorScheme) => SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: colorScheme.inverseSurface,
    actionTextColor: colorScheme.inversePrimary,
    shape: RoundedRectangleBorder(borderRadius: AppRadius.medium.circular),
  );
}
