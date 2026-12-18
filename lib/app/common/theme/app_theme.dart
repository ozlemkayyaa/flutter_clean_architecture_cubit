import 'package:app_architecture/app/common/gen/fonts.gen.dart';
import 'package:app_architecture/app/common/theme/app_color_scheme.dart';
import 'package:app_architecture/app/common/theme/app_semantic_colors.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_appbar_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_bottom_sheet_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_card_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_chip_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_dialog_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_divider_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_elevated_button_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_list_tile_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_material_banner_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_outlined_button_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_segmented_button_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_snack_bar_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_switch_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_text_button_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_text_form_field_theme.dart';
import 'package:app_architecture/app/common/theme/custom_themes/app_text_theme.dart';
import 'package:material_ui/material_ui.dart';

final class AppTheme {
  AppTheme._();

  static final ThemeData lightTheme = _build(
    colorScheme: AppColorScheme.light,
    semanticColors: AppSemanticColors.light,
  );

  static final ThemeData darkTheme = _build(
    colorScheme: AppColorScheme.dark,
    semanticColors: AppSemanticColors.dark,
  );

  static ThemeData _build({
    required ColorScheme colorScheme,
    required AppSemanticColors semanticColors,
  }) => ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: colorScheme.surface,
    fontFamily: FontFamily.plusJakartaSans,
    textTheme: AppTextTheme.textTheme,
    appBarTheme: AppAppBarTheme.of(colorScheme),
    elevatedButtonTheme: AppElevatedButtonTheme.of(colorScheme),
    outlinedButtonTheme: AppOutlinedButtonTheme.of(colorScheme),
    textButtonTheme: AppTextButtonTheme.of(colorScheme),
    inputDecorationTheme: AppTextFormFieldTheme.of(colorScheme),
    switchTheme: AppSwitchTheme.of(colorScheme),
    chipTheme: AppChipTheme.of(colorScheme),
    listTileTheme: AppListTileTheme.of(colorScheme),
    snackBarTheme: AppSnackBarTheme.of(colorScheme),
    bannerTheme: AppMaterialBannerTheme.of(colorScheme),
    segmentedButtonTheme: AppSegmentedButtonTheme.of(colorScheme),
    dividerTheme: AppDividerTheme.of(colorScheme),
    cardTheme: AppCardTheme.of(colorScheme),
    bottomSheetTheme: AppBottomSheetTheme.of(colorScheme),
    dialogTheme: AppDialogTheme.of(colorScheme),
    extensions: [semanticColors],
  );
}
