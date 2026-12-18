import 'package:app_architecture/app/common/constants/app_padding.dart';
import 'package:app_architecture/app/common/constants/app_radius.dart';
import 'package:app_architecture/app/common/constants/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

final class AppOutlinedButtonTheme {
  AppOutlinedButtonTheme._();

  static OutlinedButtonThemeData of(ColorScheme colorScheme) =>
      OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          side: BorderSide(color: colorScheme.outline),
          minimumSize: const Size.fromHeight(AppSizes.xxHuge),
          padding: AppPadding.xxLarge.horizontal,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.medium.circular,
          ),
        ),
      );
}
