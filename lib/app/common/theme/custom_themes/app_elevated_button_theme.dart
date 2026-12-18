import 'package:app_architecture/app/common/constants/app_padding.dart';
import 'package:app_architecture/app/common/constants/app_radius.dart';
import 'package:app_architecture/app/common/constants/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

final class AppElevatedButtonTheme {
  AppElevatedButtonTheme._();

  static ElevatedButtonThemeData of(ColorScheme colorScheme) =>
      ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          disabledBackgroundColor: colorScheme.onSurface.withValues(
            alpha: 0.12,
          ),
          disabledForegroundColor: colorScheme.onSurface.withValues(
            alpha: 0.38,
          ),
          elevation: 0,
          minimumSize: const Size.fromHeight(AppSizes.xxHuge),
          padding: AppPadding.xxLarge.horizontal,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.medium.circular,
          ),
        ),
      );
}
