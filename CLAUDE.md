# CLAUDE.md

Flutter Clean Architecture template: Cubit + get_it + auto_route + Dio +
freezed, an offline-first repository, secure token storage, Hive cache, a
light/dark theme, gen-l10n localization. The template repository's
`tool/apply_template.dart` copies it into a fresh `flutter create` project,
and the app grows from there.
The Example flow on the home screen is the reference for every new feature
("The Example flow" below); nothing has to be deleted before building on it.

Read this file before changing anything. The template repository's
`README.md` explains the reasons for each decision; this file lists the rules.

The general Flutter guides behind these rules are in `docs/` (`docs/README.md`
says which one fits which task). They are copies of the owner's Flutter
skills: when a matching skill is not available, read the guide in `docs/`
before the task. Where a guide disagrees with this file, this file wins (see
"Deliberate differences from the general Flutter skills" below).

## Commands

```bash
flutter pub get
dart pub global activate hottest # the test runner, once per machine
./scripts/generate.sh            # after touching a view, the router, a model, a state, assets/ or an ARB file
./scripts/generate.sh --watch    # while developing
flutter analyze                  # must be clean
hottest                          # unit, cubit, flow and convention tests
hottest --watch                  # while developing
flutter run --dart-define-from-file=config/development.json
dart format lib test
```

`app_router.gr.dart`, the `*.freezed.dart` parts and `lib/app/common/gen/`
(flutter_gen, gen-l10n) are generated, committed and excluded from analysis.
Never edit them; CI regenerates them and fails on a diff. `build.yaml` scopes
each builder to the files it reads.

Lints are very_good_analysis; `analysis_options.yaml` lists the few rules the
template turns off and why. `lib/core/analysis_options.yaml` switches core to
relative imports.

## Layout

```
lib/
├── main.dart                 # only main(): AppFunctions.init(), then runApp
├── core/                     # portable: relative imports only, never imports app/
│   ├── auth/                 # token pair, secure storage, AuthInterceptor
│   ├── cache/                # ICacheManager over a Hive strategy
│   ├── network/              # INetworkManager (Dio), NetworkResult, ApiValue, retry
│   ├── network_control/      # connectivity stream
│   ├── result/               # sealed Result / DataResult, NetworkResultMapper
│   ├── session/              # Resettable + SessionManager
│   ├── extensions/ logger/
└── app/                      # the product: package imports
    ├── main_app.dart         # root widget: MaterialApp.router, BlocProviders, overlays
    ├── main_error_app.dart   # shown when the app fails to start
    ├── common/               # config, constants, enums, theme, widgets, router, get_it, functions, l10n, gen
    └── features/
        ├── data/             # models, enums, datasources/{remote,local}, repositories
        └── presentation/<feature>/{cubit,mixin,view,widgets}/ (+ enum/ when needed)
```

Naming: `main.dart` keeps its name. The root widget and the start-up error
screen carry the app's name (`shop_app.dart` with `ShopApp` and
`ShopErrorApp`); the template's `tool/apply_template.dart` names them after
the target project. No "bootstrap" in names.

## Layer rules (pinned by `test/architecture/conventions_test.dart`)

- View → Cubit → Repository → (Datasource) → `INetworkManager` / `ICacheManager`.
  Presentation never imports a datasource; data never imports presentation;
  `common/` imports features only from `get_it/`, `router/`, `functions/`.
- A repository always exists. A datasource exists only when the repository
  combines sources (Example: remote + local). A single-source repository talks
  to the manager directly (Settings).
- Repositories return `DataResult<T>` / `Result` and never throw. Mapping from
  `NetworkResult` goes through `with NetworkResultMapper`, never a pasted
  `_toDataResult`.
- `ErrorDataResult.data` carries stale cached data for offline-first screens.
  Their cubit shows the repository's cached list first (`getCachedExamples()`),
  then the response.
- App models are freezed (`@freezed abstract class X with _$X`, a
  `const X._()` for members) and parse by hand: `fromMap` reads wire data
  through `ApiValue` (no bare `as int`, lists parsed item by item, an
  identifier through `ApiValue.requiredInt` / `requiredString`, unknown enum
  → `null`), `toMap` is written out. No json_serializable. A model the cache
  stores `implements CacheModel`; a request reads its response through
  `ResponseParser.object` / `.list` / `.none`.
- `core/` stays codegen-free: its value types are hand-written `Equatable`, so
  it can be copied without a build step. `lib/app` never imports equatable.
- Every `implements Resettable` class is listed in
  `ServiceLocator._setupSession`. One that writes its cache after an await
  keeps a session counter: `resetSession` bumps it and a response from the
  previous session is never written back (`ExampleRepositoryImpl`).
- The cache has no clear-all: a `Resettable` removes its own keys
  (`ICacheManager.remove`), so device-level entries
  (`AppCacheKeys.installMarker`, settings) outlive a session.
- No bare `catch`: `on Object catch` and a log line
  (`avoid_catches_without_on_clauses`).

## Cubits

- One cubit + one state per feature folder. The state is a freezed class in
  `<feature>_state.dart` (`part of` the cubit); the cubit file declares both
  `part '<feature>_cubit.freezed.dart';` and `part '<feature>_state.dart';`.
  One combined state class, not a union of sub-states.
- No work in the constructor: views call `load()` / `init()` /
  `startMonitoring()` explicitly.
- No UI in a cubit (no `BuildContext`, snackbar, dialog, router, copy). Load
  failures go into state as an `AppErrorCode`; a user action returns
  `Future<AppErrorCode?>` and the view mixin shows `error.message(l10n)`.
- After every `await` before an `emit`: `if (isClosed) return;`. Requests that
  can be superseded use a counter token (`_examplesRequest`).
- `copyWith(field: null)` clears the field (freezed). Never pass a possibly
  null variable to `copyWith` to mean "keep".
- Each cubit method carries one short Turkish comment line. Elsewhere a `///`
  only states a contract or a reason; views and widgets carry no comments.
- DI: app-wide cubits are lazy singletons provided with `BlocProvider.value`
  in `MainApp`; route cubits are `registerFactory` and created in the view's
  `BlocProvider(create:)`.

## Startup

- `AppFunctions.init` is the only startup path; a throw in it reaches
  `MainErrorApp`, never a splash that does not end.
- Steps that do not need each other run in one `Future.wait<void>([...])`;
  a step that needs a result follows it. Today the only step is the Hive cache
  in `ServiceLocator._setupServices`. `init` logs its duration.
- Background work starts `unawaited` and never delays splash
  (`NoNetworkCubit.startMonitoring`, a version gate's `start()`). No fixed
  `Future.delayed` at startup.
- Splash opens the first stack once its intro (`SplashIntro`) has ended and
  `SplashCubit.init` is done. `init` awaits only what decides that stack
  (`restoreSession`). The first screen's request starts there without being
  awaited (`ExampleRepository.prefetchExamples`); that screen's next read
  takes the response, so the request is sent once.
- A crash reporter (none yet) runs next to the Hive cache in one
  `Future.wait`, as one chain (Firebase → reporter). Reports raised before it
  is attached wait in a small capped buffer in `AppLogger` and are flushed
  when it is set.

## Navigation (auto_route)

- Views are `@RoutePage()` `StatelessWidget`s with a `const` constructor,
  named `<Name>View` → `<Name>Route`; register them in `AppRouter.routes`.
- A route takes the id of what it shows; a model argument is only an optional
  seed drawn while the item loads.
- Navigation code lives in the feature's single
  `mixin/<feature>_view_mixin.dart`. Never `Navigator.of` / `Navigator.push`.
- Splash builds the first stack (`SplashViewMixin.onSplashCompleted`).
  `AppFunctions.listenSessionEnd` is the only reaction to a session ending:
  `SessionManager.resetAll()` then `replaceAll([SplashRoute()])`.
- User-initiated requests run through `BlockingLoaderCubit.run` from the
  mixin. While it runs, touches are blocked by the overlay, the Android back
  button by `BlockingBackButtonDispatcher` and the back gesture by
  `BlockingPopObserver`.
- After an `await` in a mixin: `if (!context.mounted) return;`, and read the
  router / cubits before the first await.
- A store version gate is not a route: the forced gate is a root overlay that
  survives `replaceAll` and deep links (see "Adding a store version gate").

## Network, errors, auth

- Paths live in `NetworkPaths`, cache keys in `AppCacheKeys`, copy in the ARB
  files.
- User-facing error text comes from the error code: the cubit keeps
  `result.appErrorCode`, the view shows `error.message(context.l10n)`, never
  the backend's message. A body without
  `errorCode` gets one from its HTTP status (`NetworkErrorCodes.fromStatus`).
- `RetryInterceptor` retries only GET/HEAD, only on a connection error or
  502/503/504, never on a timeout. A repository never gates a request on
  `INetworkControl`: connectivity drives only the banner and the refresh on
  reconnect (`INetworkControl.onReconnected`).
- `AuthInterceptor` attaches the token, refreshes once on 401 (single flight),
  replays, and calls `onSessionExpired` exactly once when the refresh is
  rejected. A network failure during refresh keeps the session. A refresh
  outcome applies only while the stored pair is still the one it refreshed:
  a sign-out or sign-in during the refresh wins.
  `extra: {AuthInterceptor.skipAuthKey: true}` on a request opts it out.
- Tokens live only in `SecureTokenStorage` (Keychain / Keystore). Never in
  Hive, `config/*.json` or logs. A read the store refuses deletes nothing and
  is tried again; only a stored value that is not JSON is cleared.
- A fresh install starts signed out. The iOS Keychain outlives the app, so
  `AuthRepository.restoreSession` clears the keychain session while
  `AppCacheKeys.installMarker` is missing from Hive, then writes it. The
  marker is device-level: sign-out never removes it.
- `config/*.json` is compiled into the binary: public values only.

## Theme and widgets

- Colors: `AppColors` palette → `AppColorScheme.light/dark` (`ColorScheme`
  roles) + `AppSemanticColors` (`ThemeExtension` for success/warning/…).
  No `Color(0x…)` outside `app_colors.dart`.
- Material comes from `package:material_ui/material_ui.dart`. Flutter 3.50
  deprecated `package:flutter/material.dart`; `flutter analyze` flags it.
- Typography: `AppTextStyle` tokens (size/weight/height) mapped to `TextTheme`
  slots; read styles with `context.textTheme.<slot>`. `MainApp` follows the
  system text size up to 1.3×; raise the cap only after checking every screen.
- Spacing `Gap(AppSizes.x)`; padding `widget.symmetricPadding(horizontal:
  AppSizes.large)` / `AppPadding.x.all|horizontal|vertical`; radius
  `AppRadius.x.circular`.
- One-sided layout is directional (`onlyPadding(start:, end:)`,
  `EdgeInsetsDirectional`, `AlignmentDirectional`).
- Shared widgets: `AppScaffold`, `AppLoader`, `AppEmptyState`, `AppIcon`,
  `AppSnackBar.warning`, `AppConfirmDialog.show`. No private widget classes
  and no `_buildX()` methods in features; meaningful blocks are public widgets
  in `widgets/`.
- Loading, empty and error are three different UIs.
- Assets go through flutter_gen: SVG icons in `assets/icons/` (compiled at
  build time by `vector_graphics_compiler`, so the getters are
  `SvgGenImage.vec`), raster images
  in `assets/images/` (with `2.0x/` and `3.0x/` copies), fonts declared under
  `fonts:` in `pubspec.yaml`. Code reads `Assets.icons.x`, `Assets.images.x`,
  `FontFamily.x`; never an `'assets/` string, a font name or Material `Icons`.
  Icons render through `AppIcon` (size and color from `IconTheme`). A bundled
  font ships its license, registered in `AppFunctions.init`; settings opens
  `showLicensePage`, which lists it with the packages' licenses.
- `conventions_test.dart` pins that every file in `assets/` is generated or a
  declared font, and every generated entry is used in `lib/`.

## Localization

- Copy lives in `lib/app/common/l10n/app_<code>.arb`; `app_en.arb` is the
  template. gen-l10n writes `AppLocalizations` to `lib/app/common/gen/`.
  Widgets read `context.l10n.x`; code without a context (a test, a
  notification) uses `lookupAppLocalizations(locale)`. No literal in `Text`,
  `title:`, `tooltip:` or `label:`.
- Values go in through placeholders declared under `@key`; a count is an ICU
  plural (`{count, plural, =1{…} other{…}}`), a date or number a typed
  placeholder with a format. Never glue copy and values together.
- The app follows the device language until the user picks one in settings:
  `SettingsCubit.selectLanguage` stores the language tag (`null` = device) and
  `MainApp` passes it to `MaterialApp.locale`.
- Adding a language: `app_<code>.arb` with every key (its own `languageName`
  included) and the code in `CFBundleLocalizations` in `ios/Runner/Info.plist`.
- `conventions_test.dart` pins that every ARB file has the keys and declared
  placeholders of English and that every key is used in `lib/`.

## Tests

- Shared fakes in `test/support/` (`example_fakes`, `auth_fakes`,
  `settings_fakes`, `network_fakes` with `FakeHttpAdapter`). Extend them;
  never re-declare a fake in a test file. No mocking package.
- Expected copy comes from `test/support/l10n.dart` (`l10n.x`), never a
  literal.
- Per cubit: constructor makes no request, load success/failure, action
  return value, stale response loses, closed cubit.
- `app_flow_test.dart` pumps `MainApp` on the real `AppRouter` with get_it
  fakes.
- A rule broken twice gets a pin in `conventions_test.dart`.
- The runner is `hottest`: test files share warm workers. A file sets up the
  global state it reads and undoes what it changes (`getIt.reset()` closing
  cubits through `dispose:`, `Hive.close()` before `Hive.init`). `main()` only
  declares tests, plus `TestWidgetsFlutterBinding.ensureInitialized()` when a
  file needs the binding without `testWidgets`. A test hottest reports flaky
  is a leak: fix it.

## Adding a feature

1. `data/models/<name>_model.dart`, a freezed class (+ `data/enums/` for
   serialized enums).
2. Repository (interface + `Impl` in one file, `with NetworkResultMapper`);
   datasources only if it combines sources. Paths → `NetworkPaths`.
3. `presentation/<feature>/cubit/` (cubit + freezed `part` state), `mixin/`,
   `view/<feature>_view.dart` (`@RoutePage()`), `widgets/`. Copy goes into
   every ARB file.
4. Register in `ServiceLocator` in order: datasources → repositories → cubits
   (`registerFactory` for a route cubit). If the repository caches per-user
   data, implement `Resettable` and add it to `_setupSession`.
5. Add `AutoRoute(page: <Name>Route.page)` to `AppRouter`, run
   `./scripts/generate.sh`, navigate from a view mixin.
6. Tests: model parsing, repository through fakes, cubit cases above.
   `flutter analyze && hottest`.

## Wiring a real backend's auth

The infrastructure is in place; there is no sign-in screen.

1. Token refresh: pass `refreshTokens:` to `AuthInterceptor` in
   `ServiceLocator._setupServices`. Call the refresh endpoint on a separate
   `Dio` (or with `AuthInterceptor.skipAuthKey`) and return
   `TokenRefreshed(pair)`, `TokenRefreshRejected()` (refresh token invalid:
   session ends) or `TokenRefreshFailed()` (network/5xx: session kept).
2. Sign-in feature: its cubit calls `AuthRepository.saveSession(pair)` after
   the login request. Sign-out calls `AuthRepository.signOut()`; the session
   listener does the routing.
3. First stack: add `hasSession` to `SplashState` (the result of
   `restoreSession()`), then branch in `SplashViewMixin`:
   `[AuthRoute()]` or `[HomeRoute()]`, and prefetch only with a session.

## Adding a store version gate

There is none yet, and a shipped app needs one before its first release (the
audit counts a missing or silent gate as P2). Full guide:
`docs/architecture/flutter-app-update-gate.md`. In this template:

1. Policy, per platform: `min_supported_version` (block), `latest_version`
   (prompt), optional store URL; every default `''` (no gate). Source: Remote
   Config once the app has Firebase (`fetchAndActivate` on every check,
   `onConfigUpdated` listened), otherwise a config endpoint in `NetworkPaths`
   with the same keys.
2. Data: freezed `AppVersionModel` (tolerant `tryParse`: `v1.4`,
   `1.4.2-beta`, `+build`; integer compare; build numbers count only when
   both sides have one) and a policy model. A repository owns the source,
   `PackageInfo` and the platform, and returns `null` when it cannot read the
   policy; the cubit then keeps its state, so a failed refresh never lifts a
   block. An unparseable value means "no threshold" and is logged once per key.
3. `AppUpdateCubit`: app-wide lazy singleton (`BlocProvider.value` in
   `MainApp`). `start()` from `AppFunctions.init`, `unawaited`; `check()`
   single-flight, re-run on resume (`AppLifecycleListener`) and on config
   updates. It reaches the source, `PackageInfo` and `url_launcher` only
   through injected interfaces.
4. Forced: a full-screen view in `BlockSemantics`, topmost in `MainApp`'s
   builder (above `BlockingLoaderOverlay`), one button that opens the store
   (`LaunchMode.externalApplication`; App Store / Play URL computed unless the
   policy overrides it). `isNavigationBlocked` in
   `ServiceLocator._setupRouter` also returns `true` while it is up, so
   Android back is swallowed. Never a route, never a dialog.
5. Optional: a root `BlocListener` shows a confirm dialog at most once per run,
   only when a shell route (`HomeRoute`) is on the stack, never under a forced
   gate. "Later" is stored per version under an `AppCacheKeys` key and is not
   `Resettable`: it belongs to the device, not the user.
6. Copy in the ARB files, never from the remote config.
7. Backend enforcement (the only fail-closed layer, agree on it with the
   backend first): an interceptor sends `X-App-Version` / `X-App-Platform`;
   `426` or the agreed code maps to an `AppErrorCode` and the cubit's
   `forceRequired()`. The HTTP layer never navigates.
8. Tests with fakes in `test/support/`: version parse table, repository,
   cubit (no fetch in the constructor; required / optional / none; `null`
   policy keeps the block; parallel checks → one fetch; optional waits for the
   shell; Later per version), one view test.
9. Raising the minimum is a release step: build live in both stores → raise
   `latest_version` → only then `min_supported_version`, never above what the
   store serves. The app's runbook names who edits the values and the rollback
   (empty value → gate open).

## The Example flow

One complete path through every layer, used by the home screen:
`ExampleModel` → `ExampleRemoteDatasource` + `ExampleLocalDatasource` →
`ExampleRepository` (offline-first, `Resettable`) → `HomeCubit` → `HomeView`
(list, pull to refresh, swipe to delete through `BlockingLoaderCubit`), with
`test/support/example_fakes.dart` and a test per layer. It ships no data:
`config/development.json` points `API_BASE_URL` at the public demo API
JSONPlaceholder (`NetworkPaths.examples` = `/todos`), only to show the flow
over a real network; its deletes are faked (`200`, nothing removed), so a
refresh brings a deleted item back. `production.json` stays empty on purpose,
and with an empty address `DioNetworkManager` fails before sending
(`NetworkErrorCodes.noBaseUrl`) and home shows
`l10n.serverNotConfigured`. Tests never reach the demo API: they run
without the dart-define and through fakes.

A new feature copies this shape under its own name. When the app's first real
list replaces it, rename the Example classes, files, `NetworkPaths.examples`,
`AppCacheKeys.examples` and the fakes together, then regenerate, analyze and
test; apart from the prefetch in `SplashCubit`, the rest of the template does
not depend on it.

## Deliberate differences from the general Flutter skills

- Two themes (light + dark); `ColorScheme` + one `ThemeExtension`, no
  `colorChoice`.
- Token names: `AppPadding` (not `AppPaddingSize`), `AppRadius` (not
  `AppBorderType`); the padding extension takes a `double`.
- Transport type is `NetworkResult` from `INetworkManager` (not
  `ApiResponseModel`); snackbar is `AppSnackBar` (global messenger key).
- Localization is Flutter's gen-l10n (ARB → typed `AppLocalizations`), not
  easy_localization: no runtime asset loading and no global state, so the
  guides' easy_localization notes (`.tr()`, `LocaleKeys`, `ignorePluralRules`,
  loading translations in tests) do not apply. Their rules on plurals,
  placeholders, parity and dead keys do.
- Lints: very_good_analysis, not flutter_lints.
- No Firebase and no crash reporter yet: `AppLogger` writes to
  `developer.log` only. Where a guide calls `AppLogger.report`, use
  `AppLogger.instance.error` until a reporter is added (see "Startup").
- No store version gate in code yet; "Adding a store version gate" says where
  each piece goes.
- Icons are generated `Assets.icons` drawn by `AppIcon`, not an `SvgEnum`;
  flutter_gen writes to `lib/app/common/gen/`, not `lib/gen/`.
- Codegen: auto_route, freezed (models and cubit states), flutter_gen (assets
  and fonts) and gen-l10n (copy). freezed is used for value semantics only (shape A of
  flutter-codegen §4): parsing stays hand-written through `ApiValue`, no
  json_serializable. `core/` uses no codegen.
- Platform notes: `android:allowBackup="false"` (Keystore keys do not survive
  a restore) and the INTERNET permission in the main manifest. A macOS target
  needs the Keychain and `network.client` entitlements.
