import 'package:app_architecture/app/common/theme/app_color_scheme.dart';
import 'package:app_architecture/app/common/theme/app_semantic_colors.dart';
import 'package:app_architecture/app/common/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppTheme', () {
    test('light and dark themes use their own color schemes', () {
      expect(AppTheme.lightTheme.brightness, Brightness.light);
      expect(AppTheme.darkTheme.brightness, Brightness.dark);
      expect(AppTheme.lightTheme.colorScheme, AppColorScheme.light);
      expect(AppTheme.darkTheme.colorScheme, AppColorScheme.dark);
    });

    test('both themes expose semantic colors', () {
      expect(
        AppTheme.lightTheme.extension<AppSemanticColors>(),
        AppSemanticColors.light,
      );
      expect(
        AppTheme.darkTheme.extension<AppSemanticColors>(),
        AppSemanticColors.dark,
      );
    });

    test('text colors follow onSurface in both modes', () {
      expect(
        AppTheme.lightTheme.textTheme.bodyLarge?.color,
        AppColorScheme.light.onSurface,
      );
      expect(
        AppTheme.darkTheme.textTheme.bodyLarge?.color,
        AppColorScheme.dark.onSurface,
      );
    });

    test('typography is shared between modes', () {
      expect(
        AppTheme.lightTheme.textTheme.titleLarge?.fontSize,
        AppTheme.darkTheme.textTheme.titleLarge?.fontSize,
      );
    });
  });
}
