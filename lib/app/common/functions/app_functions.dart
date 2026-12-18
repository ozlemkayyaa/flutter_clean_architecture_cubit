import 'dart:async';

import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:app_architecture/app/common/gen/fonts.gen.dart';
import 'package:app_architecture/app/common/get_it/service_locator.dart';
import 'package:app_architecture/app/common/observers/app_bloc_observer.dart';
import 'package:app_architecture/app/common/router/app_router.dart';
import 'package:app_architecture/app/common/router/app_router.gr.dart';
import 'package:app_architecture/app/features/data/repositories/auth_repository.dart';
import 'package:app_architecture/app/features/presentation/no_network/cubit/no_network_cubit.dart';
import 'package:app_architecture/app/features/presentation/settings/cubit/settings_cubit.dart';
import 'package:app_architecture/core/logger/app_logger.dart';
import 'package:app_architecture/core/session/session_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class AppFunctions {
  AppFunctions._();

  static final AppFunctions instance = AppFunctions._();

  Future<void> init() async {
    final stopwatch = Stopwatch()..start();
    WidgetsFlutterBinding.ensureInitialized();
    _setupErrorLogging();
    _registerFontLicense();
    Bloc.observer = AppBlocObserver();
    await ServiceLocator.setup();
    getIt<SettingsCubit>().load();
    unawaited(getIt<NoNetworkCubit>().startMonitoring());
    listenSessionEnd();
    AppLogger.instance.info('Init took ${stopwatch.elapsedMilliseconds} ms');
  }

  // The single place that reacts to a session ending (sign-out or a rejected
  // token refresh). Screens never route to sign-in themselves.
  @visibleForTesting
  void listenSessionEnd() {
    getIt<AuthRepository>().sessionEnded.listen((_) async {
      await getIt<SessionManager>().resetAll();
      await getIt<AppRouter>().replaceAll([const SplashRoute()]);
    });
  }

  void _registerFontLicense() {
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(
        const [FontFamily.plusJakartaSans],
        await rootBundle.loadString(Assets.fonts.ofl),
      );
    });
  }

  void _setupErrorLogging() {
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      AppLogger.instance.error(
        details.exceptionAsString(),
        error: details.exception,
        stackTrace: details.stack,
      );
    };
    PlatformDispatcher.instance.onError = (error, stackTrace) {
      AppLogger.instance.error(
        'Uncaught platform error',
        error: error,
        stackTrace: stackTrace,
      );
      return true;
    };
  }
}
