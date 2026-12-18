import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/app/common/widgets/snackbar/app_snack_bar.dart';
import 'package:app_architecture/app/features/data/enums/app_theme_mode_enum.dart';
import 'package:app_architecture/app/features/presentation/settings/cubit/settings_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

mixin SettingsViewMixin {
  Future<void> selectThemeMode(BuildContext context, AppThemeMode mode) =>
      _save(context, (cubit) => cubit.selectThemeMode(mode));

  Future<void> selectLanguage(BuildContext context, Locale? locale) =>
      _save(context, (cubit) => cubit.selectLanguage(locale));

  void openLicenses(BuildContext context) => showLicensePage(context: context);

  Future<void> _save(
    BuildContext context,
    Future<AppErrorCode?> Function(SettingsCubit cubit) save,
  ) async {
    final l10n = context.l10n;
    final error = await save(context.read<SettingsCubit>());
    if (error != null) AppSnackBar.warning(message: error.message(l10n));
  }
}
