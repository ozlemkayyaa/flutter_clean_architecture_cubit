import 'package:app_architecture/app/common/constants/app_colors.dart';
import 'package:app_architecture/app/common/constants/app_radius.dart';
import 'package:material_ui/material_ui.dart';

final class AppDialogTheme {
  AppDialogTheme._();

  static DialogThemeData of(ColorScheme colorScheme) => DialogThemeData(
    backgroundColor: colorScheme.surface,
    surfaceTintColor: AppColors.transparent,
    shape: RoundedRectangleBorder(borderRadius: AppRadius.xLarge.circular),
  );
}
