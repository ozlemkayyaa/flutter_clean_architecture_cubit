import 'package:app_architecture/app/common/constants/app_padding.dart';
import 'package:app_architecture/app/common/constants/app_radius.dart';
import 'package:material_ui/material_ui.dart';

final class AppTextFormFieldTheme {
  AppTextFormFieldTheme._();

  static InputDecorationThemeData of(ColorScheme colorScheme) =>
      InputDecorationThemeData(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        contentPadding: AppPadding.medium.all,
        prefixIconColor: colorScheme.onSurfaceVariant,
        suffixIconColor: colorScheme.onSurfaceVariant,
        border: _border(colorScheme.outlineVariant),
        enabledBorder: _border(colorScheme.outlineVariant),
        focusedBorder: _border(colorScheme.primary, width: 1.5),
        errorBorder: _border(colorScheme.error),
        focusedErrorBorder: _border(colorScheme.error, width: 1.5),
        disabledBorder: _border(
          colorScheme.onSurface.withValues(alpha: 0.12),
        ),
      );

  static OutlineInputBorder _border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: AppRadius.medium.circular,
        borderSide: BorderSide(color: color, width: width),
      );
}
