import 'package:app_architecture/app/common/constants/app_colors.dart';
import 'package:app_architecture/app/common/constants/app_radius.dart';
import 'package:material_ui/material_ui.dart';

final class AppBottomSheetTheme {
  AppBottomSheetTheme._();

  static BottomSheetThemeData of(ColorScheme colorScheme) =>
      BottomSheetThemeData(
        showDragHandle: true,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: AppColors.transparent,
        dragHandleColor: colorScheme.outline,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xLarge.top),
      );
}
