import 'package:app_architecture/app/common/constants/app_colors.dart';
import 'package:app_architecture/app/common/constants/app_radius.dart';
import 'package:material_ui/material_ui.dart';

final class AppCardTheme {
  AppCardTheme._();

  static CardThemeData of(ColorScheme colorScheme) => CardThemeData(
    elevation: 0,
    margin: EdgeInsets.zero,
    color: colorScheme.surfaceContainer,
    surfaceTintColor: AppColors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: AppRadius.large.circular,
      side: BorderSide(color: colorScheme.outlineVariant),
    ),
  );
}
