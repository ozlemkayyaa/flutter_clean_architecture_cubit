import 'package:app_architecture/app/common/constants/app_colors.dart';
import 'package:material_ui/material_ui.dart';

final class AppSwitchTheme {
  AppSwitchTheme._();

  static SwitchThemeData of(ColorScheme colorScheme) => SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? colorScheme.onPrimary
          : colorScheme.outline,
    ),
    trackColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? colorScheme.primary
          : colorScheme.surfaceContainerHighest,
    ),
    trackOutlineColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? AppColors.transparent
          : colorScheme.outline,
    ),
  );
}
