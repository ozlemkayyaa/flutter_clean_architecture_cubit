import 'package:app_architecture/app/common/constants/app_text_style.dart';
import 'package:material_ui/material_ui.dart';

final class AppTextTheme {
  AppTextTheme._();

  static const TextTheme textTheme = TextTheme(
    displayLarge: AppTextStyle.header1,
    displayMedium: AppTextStyle.header2,
    displaySmall: AppTextStyle.header3,
    headlineLarge: AppTextStyle.header1,
    headlineMedium: AppTextStyle.header2,
    headlineSmall: AppTextStyle.header3,
    titleLarge: AppTextStyle.header3,
    titleMedium: AppTextStyle.subheader1,
    titleSmall: AppTextStyle.subheader2,
    bodyLarge: AppTextStyle.body1,
    bodyMedium: AppTextStyle.body2,
    bodySmall: AppTextStyle.caption,
    labelLarge: AppTextStyle.button,
    labelMedium: AppTextStyle.label,
    labelSmall: AppTextStyle.overline,
  );
}
