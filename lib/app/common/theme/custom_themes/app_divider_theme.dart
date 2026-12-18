import 'package:material_ui/material_ui.dart';

final class AppDividerTheme {
  AppDividerTheme._();

  static DividerThemeData of(ColorScheme colorScheme) => DividerThemeData(
    color: colorScheme.outlineVariant,
    thickness: 1,
    space: 1,
  );
}
