import 'package:app_architecture/app/common/constants/app_colors.dart';
import 'package:material_ui/material_ui.dart';

final class AppColorScheme {
  AppColorScheme._();

  static const ColorScheme light = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.indigo,
    onPrimary: AppColors.white,
    primaryContainer: AppColors.periwinkle,
    onPrimaryContainer: AppColors.ink,
    secondary: AppColors.teal,
    onSecondary: AppColors.white,
    secondaryContainer: AppColors.mint,
    onSecondaryContainer: AppColors.ink,
    error: AppColors.red,
    onError: AppColors.white,
    surface: AppColors.white,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.blueGrey,
    surfaceContainer: AppColors.cloud,
    surfaceContainerHighest: AppColors.cloud,
    outline: AppColors.grey,
    outlineVariant: AppColors.black12,
    inverseSurface: AppColors.ink,
    onInverseSurface: AppColors.white,
    inversePrimary: AppColors.periwinkle,
    shadow: AppColors.black,
    scrim: AppColors.black,
  );

  static const ColorScheme dark = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.periwinkle,
    onPrimary: AppColors.ink,
    primaryContainer: AppColors.indigo,
    onPrimaryContainer: AppColors.white,
    secondary: AppColors.mint,
    onSecondary: AppColors.ink,
    secondaryContainer: AppColors.teal,
    onSecondaryContainer: AppColors.white,
    error: AppColors.redAccent,
    onError: AppColors.ink,
    surface: AppColors.charcoal,
    onSurface: AppColors.mist,
    onSurfaceVariant: AppColors.grey,
    surfaceContainer: AppColors.graphite,
    surfaceContainerHighest: AppColors.graphite,
    outline: AppColors.grey,
    outlineVariant: AppColors.white24,
    inverseSurface: AppColors.mist,
    onInverseSurface: AppColors.charcoal,
    inversePrimary: AppColors.indigo,
    shadow: AppColors.black,
    scrim: AppColors.black,
  );
}
