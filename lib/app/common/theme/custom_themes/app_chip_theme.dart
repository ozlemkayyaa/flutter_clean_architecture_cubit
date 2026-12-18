import 'package:app_architecture/app/common/constants/app_padding.dart';
import 'package:app_architecture/app/common/constants/app_radius.dart';
import 'package:material_ui/material_ui.dart';

final class AppChipTheme {
  AppChipTheme._();

  static ChipThemeData of(ColorScheme colorScheme) => ChipThemeData(
    showCheckmark: false,
    padding: AppPadding.xSmall.all,
    shape: RoundedRectangleBorder(borderRadius: AppRadius.pill.circular),
  );
}
