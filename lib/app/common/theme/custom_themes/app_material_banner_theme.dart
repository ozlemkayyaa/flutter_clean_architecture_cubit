import 'package:material_ui/material_ui.dart';

final class AppMaterialBannerTheme {
  AppMaterialBannerTheme._();

  static MaterialBannerThemeData of(ColorScheme colorScheme) =>
      MaterialBannerThemeData(
        elevation: 0,
        backgroundColor: colorScheme.surfaceContainerHighest,
        dividerColor: colorScheme.outlineVariant,
      );
}
