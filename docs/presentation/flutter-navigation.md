---
name: flutter-navigation
description: >-
  Set up and maintain navigation in a Flutter app built on auto_route + Cubit +
  get_it: the router from zero (config, codegen, transitions, observers, back
  button dispatcher), route views and arguments, where navigation code lives
  (view mixin, launchers, never a cubit), splash building the first stack,
  session end and logout, tab shells and a second panel, deep links and
  notification taps that wait for the shell, and the auto_route gotchas
  (replaced push futures, maybePop + dialog race, Android back during a
  blocking request). Use when creating a router, adding a route, wiring
  login / logout redirects, adding tabs, handling links or notification taps,
  or when asked "route ekle", "navigasyon kur", "deep link", "bildirime
  tıklayınca", "logout sonrası giriş ekranı", "geri tuşu". Companion to
  flutter-clean-architecture, flutter-lifecycle-safety, flutter-testing.
---

# Flutter Navigation — auto_route + Cubit

Navigation bugs are rarely "the page did not open". They are a page opened
twice, a cleanup that never ran because the page was replaced, a deep link that
arrived before the user was signed in and vanished, a logout that left the
previous account's detail screen under the sign-in page. Read every navigation
call as a question: *what is on the stack before, what is on it after, and who
is waiting for this push to return?*

The project's `CLAUDE.md` and its existing router outrank this document. Where
they disagree with a snippet here, follow the project and mention the mismatch.

---

## 🔴 Non-negotiable rules

1. **A Cubit never navigates.** No `router`, `BuildContext`, `Navigator` or
   route class in a cubit. The cubit emits state or returns a one-shot outcome;
   the view mixin (or a launcher, §4) turns it into a push.
2. **Navigation code lives in the feature's view mixin**, or in a launcher when
   the same "open X" decision is needed from several features. Not inline in
   `build`, not in a widget under `widgets/`, not in an interceptor or a
   repository.
3. **One place decides where the app starts and where it goes when the session
   ends.** Splash builds the first stack; one app-level listener sends the user
   to sign-in on session end. Screens do not each check "am I signed in?".
4. **Routes take identifiers.** A destination that can be reached from a link
   or a notification must open from its id alone. A model argument is an
   optional seed for instant paint, never the only source of data.
5. **Route-scoped state is owned by the route.** A route's cubit is created in
   its view's `BlocProvider(create:)`, so it closes however the route leaves
   the stack (pop, replace, `replaceAll` on logout).
6. **Never rely on a push future to clean up** when the pushed page may be
   replaced. auto_route never completes the future of a replaced page.
7. **After every `await` in navigation code: `if (!context.mounted) return;`**
   Read the router and cubits you need before the first await.

---

## 🧭 Step 0 — Project discovery

Before adding anything, find:

- The router file (`common/router/app_router.dart` here) and its generated
  `*.gr.dart`; the `@AutoRouterConfig(replaceInRouteName: ...)` rule that turns
  `XView` into `XRoute`.
- How the router is registered (`getIt.registerLazySingleton<AppRouter>`) and
  how it reaches `MaterialApp.router` (observers, back button dispatcher).
- Existing helpers: a session bracket (`pushSession`), launchers
  (`*_launcher.dart`), a link manager, a notification launcher, the blocking
  loader, the view test router.
- Where splash decides the first stack and who listens for session end.

Reuse what exists. A second "open profile" helper or a second session listener
is the bug this skill exists to prevent.

---

## 1) The router from zero

```dart
@AutoRouterConfig(replaceInRouteName: 'View|Page,Route')
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => RouteType.custom(
    customRouteBuilder: <T>(context, child, page) => AppPageRoute<T>(page: page),
  );

  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: SplashRoute.page, initial: true),
    AutoRoute(page: AuthRoute.page),
    AutoRoute(page: MainRoute.page),
    AutoRoute(page: PostDetailRoute.page),
    // One flat root stack: every destination is pushed on top of the shell.
  ];
}
```

- **Flat root stack by default.** Tabs are an `IndexedStack` inside the shell
  (§5), and every detail screen is pushed on the root stack, above the bottom
  bar. Nested routers only when a tab must keep its own back stack.
- **No `path:` unless the app is URL-driven** (web, or deep links resolved by
  the router itself). On mobile, links are parsed by a link manager (§6) and
  turned into typed routes; paths add a second contract nobody tests.
- **One default transition** through `defaultRouteType`. Exceptions are
  `CustomRoute(page:, customRouteBuilder:)`, e.g. a fade-through for screens
  that grow out of a grid cell with a `Hero`, so the slide does not fight the
  growth.
- **A custom `PageRoute` keeps the platform back swipe.** If you replace
  `MaterialPageRoute`, re-implement the edge swipe (RTL-aware), respect
  `PopScope`, and disable it while a nested router below can still pop.
- **Naming gotcha:** `replaceInRouteName` replaces *every* capitalised
  `View`/`Page` in the class name: `ChatMediaViewerView` → `ChatMediaRouteerRoute`.
  Keep `View` only as the suffix.
- **Registration:** `AppRouter` is a get_it lazy singleton registered first in
  setup, so services that need `routeChanges` (the router is a `Listenable`)
  or `stackData` can take it.

Wiring at the app root (`app/<app>_app.dart`, not `main.dart`):

```dart
final routerConfig = getItAppRouter.config(
  navigatorObservers: () => [KeyboardFocusObserver(), /* analytics, SDKs */],
);
return MaterialApp.router(
  routerConfig: RouterConfig(
    routeInformationProvider: routerConfig.routeInformationProvider,
    routeInformationParser: routerConfig.routeInformationParser,
    routerDelegate: routerConfig.routerDelegate,
    backButtonDispatcher: getIt<BlockingBackButtonDispatcher>(),
  ),
  builder: (context, child) => /* blocking loader + offline overlay over child */,
);
```

- `navigatorObservers` is a **builder** (`() => [...]`): new instances per
  navigator. Observers carry cross-cutting behaviour only: dismiss the keyboard
  on push, analytics screen names, an SDK's observer.
- **Back button dispatcher that respects the blocking loader.** A scrim blocks
  touches, not Android back. Without this the route under a running request
  pops and the code after the await runs against a dead screen:

  ```dart
  /// Swallows Android system back while [isBlocked] is true.
  class BlockingBackButtonDispatcher extends RootBackButtonDispatcher {
    BlockingBackButtonDispatcher({required this.isBlocked});
    final ValueGetter<bool> isBlocked;

    @override
    Future<bool> didPopRoute() =>
        isBlocked() ? SynchronousFuture<bool>(true) : super.didPopRoute();
  }
  ```

- After touching routes: `dart run build_runner build`, then `flutter analyze`.

---

## 2) Route views and arguments

```dart
@RoutePage()
class PostDetailView extends StatelessWidget with PostDetailViewMixin {
  const PostDetailView({super.key, required this.postId, this.seed, this.showComments = false});

  final String postId;
  /// Already-loaded card, painted while the full post loads.
  final PostModel? seed;
  final bool showComments;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PostDetailCubit>(
      create: (_) => getIt<PostDetailCubit>()..open(postId, seed: seed, openComments: showComments),
      child: /* the screen, top to bottom */,
    );
  }
}
```

- **File and name:** `<feature>/view/<name>_view.dart`, class `<Name>View`,
  `@RoutePage()`, `StatelessWidget`, `const` constructor (auto_route generates
  `const XRoute()`; a fieldless mixin does not prevent `const`).
- **Arguments:** ids are required; seeds, initial tabs and flags are optional
  with defaults. No `Map<String, dynamic>` argument: a typed model or nothing.
  No callback argument for a result: return it from the route (§4).
- **Route-scoped cubit:** `registerFactory` in get_it, created in
  `BlocProvider(create:)`, started with an explicit `open(...)` / `load()`
  (no request in the constructor). A capability cubit handed into a pushed
  route is also created inside that route, never `await push(); cubit.close()`.
- **In-feature forms reuse the feature cubit**, bracketed by a session helper:

  ```dart
  extension SessionRoute on StackRouter {
    // Begins the session, pushes the route, ends the session however it returns.
    Future<T?> pushSession<T>({
      required VoidCallback begin,
      required PageRouteInfo route,
      required VoidCallback end,
    }) async {
      begin();
      try {
        return await push<T>(route);
      } finally {
        end();
      }
    }
  }
  ```

  If the form later `replace`s itself with the created item's detail, its push
  future never completes and `end` never runs: call `endX()` yourself before
  the `replace`, or `maybePop` with the result and let the opener navigate.

---

## 3) Where navigation code lives

| Kind | Home |
|---|---|
| Push / pop / replace after a user action, sheet → route, result handling | the feature's `mixin/<feature>_view_mixin.dart` |
| "Open X" needed from several features (profile: own → Profile tab, other → profile route; create post; search) | a launcher: `<thing>_launcher.dart`, a private-constructor class with static `open(context, ...)` |
| Where the app starts, what opens on a cold-start notification | splash view mixin (§4) |
| What happens when the session ends | one app-level listener (§4) |
| Incoming links and notification taps while running | link manager → shell cubit state → root listener → launcher (§6) |
| Tab switch | the shell cubit (`selectScreen(ScreenType.x)`), not the router |

```dart
class UserProfileLauncher {
  UserProfileLauncher._();

  static void open(BuildContext context, int? accountId, {bool openShop = false}) {
    final router = context.router;
    final profileCubit = context.read<ProfileCubit>();
    if (!profileCubit.isSelf(accountId)) {
      router.push(UserProfileRoute(accountId: accountId, initialTab: openShop ? UserProfileTab.shop : null));
      return;
    }
    router.popUntilRouteWithName(MainRoute.name);
    context.read<MainCubit>().selectScreen(ScreenType.profile);
  }
}
```

**Results come back through the push.** `final picked = await
context.router.push<LocationResult>(const LocationPickerRoute());` and the
picker does `context.router.maybePop(result)`. Do not pass a callback into the
route, do not park the result in a shared cubit for the opener to read.

**User-initiated requests that end in navigation** run through the blocking
loader from the mixin, then navigate on the returned outcome:

```dart
Future<void> onSubmit(BuildContext context) async {
  final router = context.router;
  final cubit = context.read<CheckoutCubit>();
  final error = await context.read<BlockingLoaderCubit>().run(cubit.submit);
  if (!context.mounted) return;
  if (error != null) return AppTopSnackbar.show(context, message: error, isError: true);
  unawaited(router.replace(const PaymentSuccessRoute()));
}
```

---

## 4) Start flow and session end

**Splash decides once and builds the whole first stack**, including the screen
a cold-start notification asked for, so back from that screen lands in the
shell:

```dart
mixin SplashViewMixin {
  void onSplashCompleted(BuildContext context, SplashState state) {
    final notificationRoute = state.hasSession && state.launchNotification != null
        ? NotificationLauncher.prepare(context, state.launchNotification!)
        : null;
    context.router.replaceAll([
      if (!state.hasSession) const AuthRoute()
      else if (state.inCreatorPanel) const CreatorMainRoute()
      else const MainRoute(),
      ?notificationRoute,
    ]);
  }
}
```

- The splash cubit does the real work (restore session, prefetch the profile
  with a timeout) and emits `completed`; the view's `BlocListener` calls the
  mixin. No fixed delay.
- **Sign-in success** → the auth mixin `replaceAll([MainRoute()])` or
  `[OnboardingRoute()]` on the outcome the cubit returned.

**Session end has exactly one listener**, registered at app start, for both
logout and a rejected token refresh:

```dart
// AppFunctions.init(), after the service locator is set up:
getIt<AuthCubit>().sessionEnded.listen((_) {
  getIt<SessionManager>().resetAll();          // every app-lifetime holder of user data
  unawaited(getItAppRouter.replaceAll([const AuthRoute()]));
});
```

- The HTTP layer never navigates. A 401 triggers a single-flight refresh; only
  a refresh rejection that means "session over" reaches the repository's
  `sessionExpired` stream, which the auth cubit turns into `sessionEnded`
  (see flutter-clean-architecture, network section).
- `replaceAll` disposes every route on the stack, so route-scoped cubits close
  by themselves (rule 5). App-lifetime cubits are emptied by `resetAll()`
  (flutter-lifecycle-safety §3).
- Logout from a screen just calls the cubit through the blocking loader; it
  does not navigate itself. The listener does.
- **A store version gate is not a route.** Forced update is an app-root
  overlay that can appear over any stack (splash included) and swallows
  Android back; the optional prompt waits for the shell. See
  flutter-app-update-gate.

**Imperative (above) vs guards.** auto_route also supports declarative
redirects: an `AutoRouteGuard` (`onNavigation(resolver, router)` →
`resolver.next()` or redirect) and `router.config(reevaluateListenable: ...)`
so guards re-run when auth changes. Prefer guards when the app is URL-driven
(web), has many independently reachable protected entry points, or routes
carry `path:`s that links resolve directly. For a mobile app with one splash,
one shell and links parsed by a manager, the imperative flow above is simpler
to test and keeps one place in charge. Pick one per project and write it in
`CLAUDE.md`; mixing both produces double redirects. (Check the guard API
against the installed auto_route version before writing one.)

---

## 5) Shells, tabs and a second panel

```dart
@RoutePage()
class MainView extends StatelessWidget with MainViewMixin {
  const MainView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MainCubit, MainState>(
      buildWhen: (p, c) => p.selectedScreen != c.selectedScreen,
      builder: (context, state) => Scaffold(
        body: IndexedStack(index: state.selectedScreen.index, children: context.read<MainCubit>().screens),
        bottomNavigationBar: AppBottomNavigationBar(
          selectedScreen: state.selectedScreen,
          onScreenSelected: context.read<MainCubit>().selectScreen,
        ),
      ),
    );
  }
}
```

- **`IndexedStack` + an enum on the shell cubit** (default): every tab keeps
  its scroll position and state; details pushed on the root stack cover the
  bottom bar. Selecting a tab never starts a request (the tab's data loads
  once and refreshes on pull).
- **`AutoTabsRouter` / nested stacks** only when a tab must keep its own back
  stack under a visible bottom bar. It brings nested routers into back
  handling, observers and tests; take it on deliberately.
- **Jump to a tab from anywhere:** `router.popUntilRouteWithName(MainRoute.name)`
  then `mainCubit.selectScreen(...)`. Put this in a launcher if more than one
  feature does it.
- **A second panel** (creator, admin) is its own shell route with its own
  shell cubit, entered with `push` or `replaceAll` and left with `maybePop` or
  `replaceAll`. Remember the last panel in the session so splash can reopen
  it. Suspend media / sockets that belong to the other panel on the way in.

---

## 6) Deep links and notification taps

The hard part is timing: a link can arrive before sign-in, during onboarding,
inside the other panel, or while a blocking request runs.

```
OS link stream (app_links) ─┐
                            ▼
LinkManager (app lifetime)  parse → sealed destination; hold as pending
    │   listens to router (Listenable): on every route change, retry pending
    │   offers only when: session ∧ user panel ∧ MainRoute in stackData
    ▼
MainCubit.state.sharedLink  (written, then consumed and cleared)
    ▼
root BlocListener in app builder → navigatorKey.currentContext
    ▼
SharedLinkLauncher.open(context)  resolve under blocking loader → mounted? → push on top
```

- **One owner for incoming links** (`InviteLinkManager` here), started at app
  init. It parses every URL form (universal link and custom scheme) into a
  sealed destination, validates ids before storing, and drops anything
  malformed.
- **Pending until the shell is open.** Signup-only tokens (an invite code)
  are persisted until registration consumes them; content links are kept in
  memory only. `resetSession()` drops pending content links so the next
  account does not open the previous one's link.
- **Handing off:** the manager exposes a broadcast stream; the shell cubit
  writes the destination into state (clearing first, so the same link twice is
  a new event); a root `BlocListener` with `listenWhen: current.x != null &&
  current.x != previous.x` calls the launcher with
  `getItAppRouter.navigatorKey.currentContext`. This is the one place where a
  state field + listener is right: the event comes from outside the app, not
  from a user action whose method could return it.
- **Launcher:** resolve what needs the network (a storefront slug → account
  id) under the blocking loader, check `context.mounted`, then push **on top of
  whatever is open**. Own content resolves to the own tab (via the profile
  launcher), not to a "view as stranger" screen.
- **Notifications:** one `NotificationLauncher` with two entry points.
  `prepare(context, destination) → PageRouteInfo?` builds the route (and
  primes the cubit data the detail needs) for splash's cold-start stack;
  `open(context, destination)` handles a tap while running: push the route,
  or for inbox-like destinations pop to the shell and select the tab.
- **Without a deep-link SDK there are no deferred links**: a link tapped
  before install is lost after the store. Say so in the manager's `///`.

---

## 7) Gotchas (each one shipped as a bug somewhere)

- **A replaced page's push future never completes** (auto_route removes it
  without a pop). Code after `await router.push(...)`, including a
  `pushSession` `end`, does not run on the replace path. Pop with a result, or
  do the cleanup before replacing.
- **`maybePop()` then `showDialog` in the same frame cancels the pop.**
  `maybePop` awaits `willPop`; the dialog route lands meanwhile and the
  navigator forgets the pop. Close synchronously first
  (`router.popUntilRouteWithName(XRoute.name)`), and when a pushed page's
  result may arrive before it settled, `await WidgetsBinding.instance.endOfFrame`
  before handling it.
- **Context after an await** is the most common crash and the most common
  "pushed onto the wrong screen". Capture `context.router` and cubits first.
- **Android back during a request**: the blocking dispatcher (§1). A screen
  that must not be left (payment in progress) also carries `PopScope`; a dirty
  form uses `PopScope(canPop: !isDirty)` and the mixin asks before discarding.
- **Opening the same route twice** from a fast double tap: nothing in the
  router prevents it. Where a duplicate would be harmful (a payment, a create
  flow), the mixin checks `router.current.name` or runs the push behind the
  blocking loader.
- **`replace` vs `replaceAll` vs `push`:** `push` when back should return
  here; `replace` for a step the user must not return to (processing →
  success); `replaceAll` only for session boundaries (splash, sign-in done,
  session end, panel switch).
- **`popUntilRouteWithName` with a name that is not on the stack** does not
  stop where you meant. Only use it for routes that are always below (the
  shell, the flow's first page).
- **Keyboard stays up over the next page** unless an observer dismisses it
  on push.

---

## 8) Testing

See flutter-testing for the harness. Navigation-specific rules:

- Run the view on a **real router** (`ViewTestRouter(initial:, pages:,
  markers:)`): real pages for what the test exercises, marker pages registered
  only by name for destinations. Assert `router.stackNames`, not that a widget
  of the destination type exists.
- Test the session-end path: emit `sessionEnded` → stack is `[AuthRoute]`,
  every app-lifetime cubit is reset.
- Test link timing: link before sign-in → nothing; sign in → opened once.
  Link in the second panel → opened after returning to the shell. Link, then
  logout, then another account → not opened.
- A pushed route whose cubit runs timers: pop it at the end of the test, or
  the pending timer fails the test.

---

## Adding a route — checklist

1. `<feature>/view/<name>_view.dart`, `@RoutePage()`, Stateless, `const`,
   ids required, seed optional, class name ends in `View` only once.
2. Route-scoped cubit: `registerFactory` + `BlocProvider(create:)` + explicit
   `open()` / `load()`.
3. Add `AutoRoute(page: XRoute.page)` (or a `CustomRoute`) to `app_router.dart`;
   `dart run build_runner build`.
4. Navigation call in the feature's view mixin, or in a launcher if a second
   feature needs the same decision.
5. Reachable from a link or a notification? Add the destination case to the
   link parser / `NotificationLauncher.prepare` and open it from its id.
6. Project-specific registrars (an assistant SDK's screen registry, analytics
   names) updated, if the project has them.
7. `flutter analyze`; a view test that asserts the stack after the action.

## Self-check

- [ ] No cubit, widget under `widgets/`, interceptor or repository navigates.
- [ ] Splash is the only place that builds the first stack; one listener handles session end.
- [ ] Every destination opens from its id; no `Map` arguments; results return through `push<T>`.
- [ ] Route-scoped cubits are created in `BlocProvider(create:)`; nothing closes a cubit after `await push()`.
- [ ] No cleanup depends on the future of a page that may be replaced.
- [ ] `context.mounted` checked after every await; router and cubits captured before it.
- [ ] Android back is swallowed while the blocking loader runs; must-not-leave screens use `PopScope`.
- [ ] Links and notification taps wait for the shell, survive the panel switch, and are dropped on session reset.
- [ ] No dialog shown in the same frame as a `maybePop`.
- [ ] Tests assert `stackNames` for the navigation they cover.
