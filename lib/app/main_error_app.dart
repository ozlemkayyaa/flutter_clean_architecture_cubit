import 'package:app_architecture/app/common/constants/app_sizes.dart';
import 'package:app_architecture/app/common/gen/app_localizations.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/app/common/theme/app_theme.dart';
import 'package:app_architecture/core/extensions/widgets/padding_extensions.dart';
import 'package:material_ui/material_ui.dart';

/// Shown when startup fails (storage cannot open, setup throws) instead of an
/// endless splash. No retry button on purpose: a half-initialised service
/// locator cannot be set up twice in one process.
class MainErrorApp extends StatelessWidget {
  const MainErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appName,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: Text(
              context.l10n.startupError,
              textAlign: TextAlign.center,
            ).symmetricPadding(horizontal: AppSizes.xxLarge),
          ),
        ),
      ),
    );
  }
}
