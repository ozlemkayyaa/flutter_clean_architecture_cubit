import 'package:app_architecture/app/common/constants/app_sizes.dart';
import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/app/common/widgets/icon/app_icon.dart';
import 'package:app_architecture/app/common/widgets/scaffold/app_scaffold.dart';
import 'package:app_architecture/app/features/presentation/settings/cubit/settings_cubit.dart';
import 'package:app_architecture/app/features/presentation/settings/mixin/settings_view_mixin.dart';
import 'package:app_architecture/app/features/presentation/settings/widgets/language_selector.dart';
import 'package:app_architecture/app/features/presentation/settings/widgets/theme_mode_selector.dart';
import 'package:app_architecture/core/extensions/widgets/padding_extensions.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class SettingsView extends StatelessWidget with SettingsViewMixin {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.settingsTitle,
      applyBodyPadding: false,
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          return ListView(
            children: [
              ListTile(
                leading: AppIcon(Assets.icons.palette),
                title: Text(context.l10n.settingsTheme),
              ),
              ThemeModeSelector(
                selected: state.settings.appThemeMode,
                onSelected: (mode) => selectThemeMode(context, mode),
              ),
              const Divider().symmetricPadding(vertical: AppSizes.small),
              ListTile(
                leading: AppIcon(Assets.icons.language),
                title: Text(context.l10n.settingsLanguage),
              ),
              LanguageSelector(
                selected: state.locale,
                onSelected: (locale) => selectLanguage(context, locale),
              ),
              const Divider().symmetricPadding(vertical: AppSizes.small),
              ListTile(
                leading: AppIcon(Assets.icons.fileText),
                title: Text(context.l10n.settingsLicenses),
                onTap: () => openLicenses(context),
              ),
            ],
          );
        },
      ),
    );
  }
}
