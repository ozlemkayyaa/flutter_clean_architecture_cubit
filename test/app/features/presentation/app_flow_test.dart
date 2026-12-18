import 'dart:async';

import 'package:app_architecture/app/common/functions/app_functions.dart';
import 'package:app_architecture/app/common/gen/app_localizations.dart';
import 'package:app_architecture/app/common/get_it/service_locator.dart';
import 'package:app_architecture/app/common/router/app_router.dart';
import 'package:app_architecture/app/common/router/app_router.gr.dart';
import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:app_architecture/app/features/data/repositories/auth_repository.dart';
import 'package:app_architecture/app/features/presentation/blocking_loader/cubit/blocking_loader_cubit.dart';
import 'package:app_architecture/app/features/presentation/home/cubit/home_cubit.dart';
import 'package:app_architecture/app/features/presentation/no_network/cubit/no_network_cubit.dart';
import 'package:app_architecture/app/features/presentation/settings/cubit/settings_cubit.dart';
import 'package:app_architecture/app/features/presentation/splash/cubit/splash_cubit.dart';
import 'package:app_architecture/app/main_app.dart';
import 'package:app_architecture/core/network/network.dart';
import 'package:app_architecture/core/network_control/network_control.dart';
import 'package:app_architecture/core/result/result.dart';
import 'package:app_architecture/core/session/session_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/auth_fakes.dart';
import '../../../support/example_fakes.dart';
import '../../../support/l10n.dart';
import '../../../support/network_fakes.dart';
import '../../../support/settings_fakes.dart';

void main() {
  late FakeExampleRepository exampleRepository;
  late FakeNetworkControl networkControl;
  late FakeAuthRepository authRepository;
  late AppRouter router;

  setUp(() {
    exampleRepository = FakeExampleRepository()
      ..examplesResult = SuccessDataResult<List<ExampleModel>>(
        data: [
          example(title: 'First example'),
          example(id: 2, title: 'Second example'),
        ],
      );
    networkControl = FakeNetworkControl();
    authRepository = FakeAuthRepository();
    getIt
      ..registerSingleton<AuthRepository>(authRepository)
      ..registerSingleton<SessionManager>(
        SessionManager(() => [exampleRepository]),
      )
      ..registerLazySingleton<SettingsCubit>(
        () => SettingsCubit(settingsRepository: FakeSettingsRepository()),
        dispose: (cubit) => cubit.close(),
      )
      ..registerLazySingleton<BlockingLoaderCubit>(
        BlockingLoaderCubit.new,
        dispose: (cubit) => cubit.close(),
      )
      ..registerLazySingleton<NoNetworkCubit>(
        () => NoNetworkCubit(networkControl: networkControl),
        dispose: (cubit) => cubit.close(),
      )
      ..registerFactory<SplashCubit>(
        () => SplashCubit(
          authRepository: authRepository,
          exampleRepository: exampleRepository,
        ),
      )
      ..registerFactory<HomeCubit>(
        () => HomeCubit(
          exampleRepository: exampleRepository,
          networkControl: networkControl,
        ),
      );
    router = AppRouter(
      isNavigationBlocked: () => getIt<BlockingLoaderCubit>().state.isBlocking,
    );
    getIt.registerSingleton<AppRouter>(router);
  });

  tearDown(() async {
    await getIt.reset();
    await networkControl.dispose();
    await authRepository.dispose();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const MainApp());
    await tester.pumpAndSettle();
  }

  List<String?> stackNames() =>
      router.stack.map((route) => route.name).toList();

  Future<void> swipeBack(WidgetTester tester) async {
    Future<void> send(String method, [Object? arguments]) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.backGesture.name,
          SystemChannels.backGesture.codec.encodeMethodCall(
            MethodCall(method, arguments),
          ),
          (_) {},
        );
    await send('startBackGesture', {
      'touchOffset': <double>[5, 300],
      'progress': 0.0,
      'swipeEdge': 0,
    });
    await send('commitBackGesture');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('splash plays its intro, then home opens with the list', (
    tester,
  ) async {
    await tester.pumpWidget(const MainApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(stackNames(), [SplashRoute.name]);
    expect(authRepository.restoreCalls, 1);
    expect(exampleRepository.prefetchCalls, 1);

    await tester.pumpAndSettle();

    expect(stackNames(), [HomeRoute.name]);
    expect(find.text('First example'), findsOneWidget);
  });

  testWidgets('with animations disabled splash opens home at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(const MainApp());
    await tester.pump();
    await tester.pump();

    expect(stackNames(), [HomeRoute.name]);
  });

  testWidgets('the settings action pushes settings on top of home', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip(l10n.settingsTitle));
    await tester.pumpAndSettle();

    expect(stackNames(), [HomeRoute.name, SettingsRoute.name]);
  });

  testWidgets('settings opens the licenses page, and back closes it', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip(l10n.settingsTitle));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(l10n.settingsLicenses));
    await tester.tap(find.text(l10n.settingsLicenses));
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsNothing);
    expect(stackNames(), [HomeRoute.name, SettingsRoute.name]);
  });

  testWidgets('the Android back gesture waits for a blocking request', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip(l10n.settingsTitle));
    await tester.pumpAndSettle();
    final request = Completer<void>();
    unawaited(getIt<BlockingLoaderCubit>().run(() => request.future));

    await swipeBack(tester);

    expect(stackNames(), [HomeRoute.name, SettingsRoute.name]);

    request.complete();
    await tester.pumpAndSettle();
    await swipeBack(tester);

    expect(stackNames(), [HomeRoute.name]);
  });

  testWidgets('a failed delete keeps the row and shows the mapped message', (
    tester,
  ) async {
    exampleRepository.deleteResult = const ErrorResult(
      message: 'raw backend text',
      errorCode: NetworkErrorCodes.connection,
    );
    await pumpApp(tester);

    await tester.drag(find.text('First example'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.delete));
    await tester.pumpAndSettle();

    expect(exampleRepository.deletedIds, [1]);
    expect(find.text('First example'), findsOneWidget);
    expect(find.text(l10n.noInternetConnection), findsOneWidget);
    expect(getIt<BlockingLoaderCubit>().state.isBlocking, false);
  });

  testWidgets('a successful delete removes the row', (tester) async {
    await pumpApp(tester);

    await tester.drag(find.text('First example'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text(l10n.deleteConfirmTitle), findsOneWidget);
    await tester.tap(find.text(l10n.delete));
    await tester.pumpAndSettle();

    expect(find.text('First example'), findsNothing);
    expect(find.text('Second example'), findsOneWidget);
  });

  testWidgets('a delete that is not confirmed sends nothing', (tester) async {
    await pumpApp(tester);

    await tester.drag(find.text('First example'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.cancel));
    await tester.pumpAndSettle();

    expect(exampleRepository.deletedIds, isEmpty);
    expect(find.text('First example'), findsOneWidget);
    expect(stackNames(), [HomeRoute.name]);
  });

  testWidgets('an app that starts offline shows the banner', (tester) async {
    networkControl.status = ConnectionStatus.offline;
    await getIt<NoNetworkCubit>().startMonitoring();

    await pumpApp(tester);

    expect(find.text(l10n.noInternetConnection), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(l10n.homeTitle)).dy,
      greaterThan(
        tester.getBottomLeft(find.text(l10n.noInternetConnection)).dy,
      ),
    );
  });

  testWidgets('the offline banner follows the connection', (tester) async {
    await getIt<NoNetworkCubit>().startMonitoring();
    await pumpApp(tester);
    expect(find.byType(MaterialBanner), findsNothing);

    networkControl.emit(ConnectionStatus.offline);
    await tester.pumpAndSettle();
    expect(find.text(l10n.noInternetConnection), findsOneWidget);

    networkControl.emit(ConnectionStatus.online);
    await tester.pumpAndSettle();
    expect(find.byType(MaterialBanner), findsNothing);
  });

  testWidgets('the offline banner moves the screen below only down', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 120);
    addTearDown(tester.view.resetPadding);
    await getIt<NoNetworkCubit>().startMonitoring();
    await pumpApp(tester);
    double titleTop() => tester.getTopLeft(find.text(l10n.homeTitle)).dy;
    final tops = [titleTop()];

    networkControl.emit(ConnectionStatus.offline);
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      tops.add(titleTop());
    }

    expect(tops, orderedEquals([...tops]..sort()));
    expect(tops.last, greaterThan(tops.first));
  });

  testWidgets('a session that ends resets user data and restarts at splash', (
    tester,
  ) async {
    AppFunctions.instance.listenSessionEnd();
    await pumpApp(tester);
    await tester.tap(find.byTooltip(l10n.settingsTitle));
    await tester.pumpAndSettle();

    authRepository.expireSession();
    await tester.pumpAndSettle();

    expect(exampleRepository.resetCalls, 1);
    expect(stackNames(), [HomeRoute.name]);
    expect(authRepository.restoreCalls, 2);
  });

  testWidgets('a language picked in settings re-renders the app in it', (
    tester,
  ) async {
    final turkish = lookupAppLocalizations(const Locale('tr'));
    await pumpApp(tester);
    await tester.tap(find.byTooltip(l10n.settingsTitle));
    await tester.pumpAndSettle();

    await tester.tap(find.text(turkish.languageName));
    await tester.pumpAndSettle();

    expect(find.text(turkish.settingsTitle), findsOneWidget);
    expect(getIt<SettingsCubit>().state.locale, const Locale('tr'));
  });
}
