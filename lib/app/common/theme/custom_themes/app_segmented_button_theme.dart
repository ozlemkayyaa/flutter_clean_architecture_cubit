import 'package:material_ui/material_ui.dart';

final class AppSegmentedButtonTheme {
  AppSegmentedButtonTheme._();

  static SegmentedButtonThemeData of(ColorScheme colorScheme) =>
      SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      );
}
