import 'package:app_architecture/app/common/gen/app_localizations.dart';
import 'package:app_architecture/app/common/get_it/service_locator.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/app/common/router/app_router.dart';
import 'package:app_architecture/app/common/theme/app_theme.dart';
import 'package:app_architecture/app/common/widgets/snackbar/app_snack_bar.dart';
import 'package:app_architecture/app/features/presentation/blocking_loader/cubit/blocking_loader_cubit.dart';
import 'package:app_architecture/app/features/presentation/blocking_loader/widgets/blocking_loader_overlay.dart';
import 'package:app_architecture/app/features/presentation/no_network/cubit/no_network_cubit.dart';
import 'package:app_architecture/app/features/presentation/no_network/widgets/no_network_banner.dart';
import 'package:app_architecture/app/features/presentation/settings/cubit/settings_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  static const double _maxTextScaleFactor = 1.3;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SettingsCubit>.value(value: getIt<SettingsCubit>()),
        BlocProvider<NoNetworkCubit>.value(value: getIt<NoNetworkCubit>()),
        BlocProvider<BlockingLoaderCubit>.value(
          value: getIt<BlockingLoaderCubit>(),
        ),
      ],
      child:
          BlocSelector<
            SettingsCubit,
            SettingsState,
            ({ThemeMode themeMode, Locale? locale})
          >(
            selector: (state) =>
                (themeMode: state.themeMode, locale: state.locale),
            builder: (context, settings) {
              return MaterialApp.router(
                onGenerateTitle: (context) => context.l10n.appName,
                locale: settings.locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                debugShowCheckedModeBanner: false,
                scaffoldMessengerKey: AppSnackBar.messengerKey,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: settings.themeMode,
                routerConfig: getIt<AppRouter>().routerConfig,
                builder: (context, child) => MediaQuery.withClampedTextScaling(
                  maxScaleFactor: _maxTextScaleFactor,
                  child: BlockingLoaderOverlay(
                    child: NoNetworkBanner(
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }
}
