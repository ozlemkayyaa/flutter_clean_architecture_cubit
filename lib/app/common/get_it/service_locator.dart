import 'package:app_architecture/app/common/config/app_config.dart';
import 'package:app_architecture/app/common/router/app_router.dart';
import 'package:app_architecture/app/features/data/datasources/local/example_local_datasource.dart';
import 'package:app_architecture/app/features/data/datasources/remote/example_remote_datasource.dart';
import 'package:app_architecture/app/features/data/repositories/auth_repository.dart';
import 'package:app_architecture/app/features/data/repositories/example_repository.dart';
import 'package:app_architecture/app/features/data/repositories/settings_repository.dart';
import 'package:app_architecture/app/features/presentation/blocking_loader/cubit/blocking_loader_cubit.dart';
import 'package:app_architecture/app/features/presentation/home/cubit/home_cubit.dart';
import 'package:app_architecture/app/features/presentation/no_network/cubit/no_network_cubit.dart';
import 'package:app_architecture/app/features/presentation/settings/cubit/settings_cubit.dart';
import 'package:app_architecture/app/features/presentation/splash/cubit/splash_cubit.dart';
import 'package:app_architecture/core/auth/auth.dart';
import 'package:app_architecture/core/cache/cache.dart';
import 'package:app_architecture/core/logger/app_logger.dart';
import 'package:app_architecture/core/network/network.dart';
import 'package:app_architecture/core/network_control/network_control.dart';
import 'package:app_architecture/core/session/session_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

final GetIt getIt = GetIt.instance;

/// Setup order: router → services → datasources → repositories → cubits →
/// session. Each layer only resolves what the previous ones registered.
class ServiceLocator {
  ServiceLocator._();

  static Future<void> setup() async {
    _setupRouter();
    await _setupServices();
    _setupDataSources();
    _setupRepositories();
    _setupCubits();
    _setupSession();
  }

  static void _setupRouter() {
    getIt.registerLazySingleton<AppRouter>(
      () => AppRouter(
        isNavigationBlocked: () =>
            getIt<BlockingLoaderCubit>().state.isBlocking,
      ),
    );
  }

  static Future<void> _setupServices() async {
    if (AppConfig.apiBaseUrl.isEmpty) {
      AppLogger.instance.warning(
        'API_BASE_URL is empty: requests fail until it is set in '
        'config/<env>.json.',
      );
    }
    getIt.registerLazySingleton<ITokenStorage>(SecureTokenStorage.new);
    getIt.registerLazySingleton<INetworkManager>(
      () => DioNetworkManager(
        baseUrl: AppConfig.apiBaseUrl,
        interceptors: (dio) => [
          AuthInterceptor(
            dio: dio,
            tokenStorage: getIt<ITokenStorage>(),
            onSessionExpired: () => getIt<AuthRepository>().expireSession(),
            // refreshTokens: plug the backend's refresh call in here.
          ),
        ],
        enableRetry: true,
        logPrint: kDebugMode
            ? (object) => AppLogger.instance.debug('$object')
            : null,
      ),
    );
    getIt.registerLazySingleton<INetworkControl>(NetworkControl.new);

    final cacheManager = CacheManager(strategy: HiveCacheStrategy());
    await cacheManager.init();
    getIt.registerSingleton<ICacheManager>(cacheManager);
  }

  static void _setupDataSources() {
    getIt.registerLazySingleton<ExampleRemoteDatasource>(
      () =>
          ExampleRemoteDatasourceImpl(networkManager: getIt<INetworkManager>()),
    );
    getIt.registerLazySingleton<ExampleLocalDatasource>(
      () => ExampleLocalDatasourceImpl(cacheManager: getIt<ICacheManager>()),
    );
  }

  static void _setupRepositories() {
    getIt.registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        tokenStorage: getIt<ITokenStorage>(),
        cacheManager: getIt<ICacheManager>(),
      ),
    );
    getIt.registerLazySingleton<ExampleRepository>(
      () => ExampleRepositoryImpl(
        remoteDatasource: getIt<ExampleRemoteDatasource>(),
        localDatasource: getIt<ExampleLocalDatasource>(),
      ),
    );
    getIt.registerLazySingleton<SettingsRepository>(
      () => SettingsRepositoryImpl(cacheManager: getIt<ICacheManager>()),
    );
  }

  // App-wide cubits are lazy singletons provided at the root with
  // BlocProvider.value; route cubits are factories created in the view's
  // BlocProvider(create:) so they close with the route.
  static void _setupCubits() {
    getIt.registerLazySingleton<SettingsCubit>(
      () => SettingsCubit(settingsRepository: getIt<SettingsRepository>()),
    );
    getIt.registerLazySingleton<NoNetworkCubit>(
      () => NoNetworkCubit(networkControl: getIt<INetworkControl>()),
    );
    getIt.registerLazySingleton<BlockingLoaderCubit>(BlockingLoaderCubit.new);
    getIt.registerFactory<SplashCubit>(
      () => SplashCubit(
        authRepository: getIt<AuthRepository>(),
        exampleRepository: getIt<ExampleRepository>(),
      ),
    );
    getIt.registerFactory<HomeCubit>(
      () => HomeCubit(
        exampleRepository: getIt<ExampleRepository>(),
        networkControl: getIt<INetworkControl>(),
      ),
    );
  }

  // Every app-lifetime holder of per-user data, emptied when the session ends.
  // Adding a singleton that caches user data means adding it here.
  static void _setupSession() {
    getIt.registerLazySingleton<SessionManager>(
      () => SessionManager(() => [getIt<ExampleRepository>()]),
    );
  }
}
