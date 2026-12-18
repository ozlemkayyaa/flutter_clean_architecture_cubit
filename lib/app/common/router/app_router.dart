import 'package:app_architecture/app/common/observers/blocking_pop_observer.dart';
import 'package:app_architecture/app/common/observers/keyboard_dismiss_observer.dart';
import 'package:app_architecture/app/common/router/app_router.gr.dart';
import 'package:app_architecture/app/common/router/blocking_back_button_dispatcher.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

/// One flat root stack: every destination is pushed on top of the previous
/// one. Splash is the only place that builds the first stack, and the app's
/// session-end listener the only place that resets it.
@AutoRouterConfig(replaceInRouteName: 'View,Route')
final class AppRouter extends RootStackRouter {
  AppRouter({required bool Function() isNavigationBlocked})
    : _backButtonDispatcher = BlockingBackButtonDispatcher(
        isBlocked: isNavigationBlocked,
      );

  final BlockingBackButtonDispatcher _backButtonDispatcher;

  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: SplashRoute.page, initial: true),
    AutoRoute(page: HomeRoute.page),
    AutoRoute(page: SettingsRoute.page),
  ];

  /// Built once: the app root rebuilds on theme changes, and
  /// `MaterialApp.router` must keep the same parser and provider.
  late final RouterConfig<UrlState> routerConfig = _buildRouterConfig();

  RouterConfig<UrlState> _buildRouterConfig() {
    final defaults = config(
      navigatorObservers: () => [
        KeyboardDismissObserver(),
        BlockingPopObserver(isBlocked: _backButtonDispatcher.isBlocked),
      ],
    );
    return RouterConfig(
      routeInformationProvider: defaults.routeInformationProvider,
      routeInformationParser: defaults.routeInformationParser,
      routerDelegate: defaults.routerDelegate,
      backButtonDispatcher: _backButtonDispatcher,
    );
  }
}
