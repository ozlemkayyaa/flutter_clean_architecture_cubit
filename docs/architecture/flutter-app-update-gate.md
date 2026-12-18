---
name: flutter-app-update-gate
description: >-
  Add or review a store version gate in a Flutter app (Cubit + get_it +
  auto_route): a forced update that blocks an unsupported build and an
  optional "new version available" prompt, driven by Firebase Remote Config
  (per-platform minimum / latest version, store URL) and optionally enforced by
  the backend (426 / error code). Covers tolerant version parsing, fail-open vs
  fail-closed, an app-root blocking overlay instead of a dialog, Android back,
  re-checking on resume and on real-time config updates, opening the store,
  "Later" remembered per version, localized copy, tests, and the release
  procedure for raising the minimum. Use when asked "force update ekle",
  "zorunlu güncelleme", "minimum sürüm", "eski sürümü kapat", "güncelleme
  ekranı", "yeni sürüm var uyarısı", "remote config ile sürüm kontrolü",
  "in-app update", or when reviewing an existing update check. Companion to
  flutter-navigation, flutter-clean-architecture, flutter-local-storage,
  flutter-testing.
---

# Flutter App Update Gate — forced + optional update

An update gate is a kill switch that runs on every user's phone. It fails in
two directions, and both are bad:

- **Fails open by accident**: the check never really runs (defaults only, a
  parse error swallowed), so the broken build you wanted to retire keeps
  talking to a backend that no longer understands it.
- **Fails closed by accident**: a typo in the console or a minimum set above
  what the store actually serves locks every user out, and there is no app
  update to fix it.

Design for "open on doubt, closed on certainty", make every silent path
visible in the crash reporter, and treat raising the minimum as a release step
with an order (§8).

The project's `CLAUDE.md` outranks this document.

---

## 🔴 Non-negotiable rules

1. **Two thresholds, per platform.** `min_supported_version` (hard block) and
   `latest_version` (soft prompt), separately for iOS and Android: the two
   stores never ship on the same day. One boolean "force" flag next to one
   version cannot express "suggest 1.4, require 1.2".
2. **Actually fetch.** `setDefaults` alone means the console is never read.
   `fetchAndActivate()` on every check (the SDK throttles with
   `minimumFetchInterval`), plus the real-time `onConfigUpdated` listener.
3. **Unreadable means open, and gets reported.** Empty value: no threshold,
   silently. Non-empty but unparseable: no threshold, **and** a non-fatal
   report, once per key per process. Never `int.parse` on a console value.
4. **The forced gate is an app-root overlay, not a route and not a dialog.**
   It sits above the navigator (like a no-network or blocking-loader overlay),
   so splash timing, deep links and `replaceAll` cannot remove it, and the root
   back button dispatcher swallows Android back while it is up.
   `barrierDismissible: false` does **not** stop Android back on a dialog.
5. **The button opens the store.** A forced dialog with no store link that
   reopens itself in a loop is a dead end, not a gate.
6. **Never delay startup for the check.** It runs in the background from app
   init; the overlay appears whenever the answer arrives. No fixed splash wait.
7. **Re-check on resume and on config update.** A user who keeps the app in the
   background for a week must still hit the gate.
8. **Copy comes from the app's localization, not from Remote Config.** One
   remote message field ends up shown in one language to everyone.
9. **The cubit never touches Firebase or `PackageInfo` directly.** A service
   behind an interface does; the cubit is tested with a fake.

---

## 🧭 Step 0 — Project discovery

- Is Firebase already initialized (`firebase_core`)? Then Remote Config costs
  one package. If not, a backend endpoint (`GET /app/config`) is the source and
  the rest of this skill stays the same.
- Store identities: App Store numeric id (App Store Connect), Android
  `applicationId` of the **production** build (`android/app/build.gradle`).
  A test id (`com.x.test`) in the repo means: read the package name at runtime
  from `PackageInfo.packageName`, don't hard-code it.
- Existing root overlays (no-network, blocking loader) and the back button
  dispatcher: the gate joins them.
- Where does the app know "a shell is open" (user / creator main route on the
  stack)? The optional prompt waits for that.
- A device-lifetime key/value box (Hive / prefs) for "Later".
- `url_launcher` (likely present) and `package_info_plus` (often transitive:
  make it a direct dependency).

---

## 1) The policy

| Remote Config key | Meaning | Default |
|---|---|---|
| `ios_min_supported_version` / `android_min_supported_version` | below → app unusable | `''` (no gate) |
| `ios_latest_version` / `android_latest_version` | below → prompt once | `''` |
| `ios_store_url` / `android_store_url` | override store page | `''` → computed |

Computed store pages: iOS `https://apps.apple.com/app/id<APP_STORE_ID>`,
Android `https://play.google.com/store/apps/details?id=<PackageInfo.packageName>`.

```dart
class AppUpdatePolicyModel extends Equatable {
  final AppVersionModel installed;
  final AppVersionModel? minSupported; // null = no threshold
  final AppVersionModel? latest;
  final Uri? storeUri;
  bool get isUnsupported => minSupported != null && installed.isOlderThan(minSupported!);
  bool get isOutdated => latest != null && installed.isOlderThan(latest!);
}

enum AppUpdateRequirement { none, optional, required;
  static AppUpdateRequirement of(AppUpdatePolicyModel p) =>
      p.isUnsupported ? required : p.isOutdated ? optional : none;
}
```

Required wins over optional: never show the soft prompt on top of the block.

---

## 2) Version parsing — tolerant, with build numbers

Console values are typed by humans: `1.4`, `v1.4.2`, `1.4.2-beta`, ` 1.4.2 `.

```dart
static final _pattern = RegExp(
  r'^v?(\d+)(?:\.(\d+))?(?:\.(\d+))?(?:-[0-9A-Za-z.-]+)?(?:\+(\d+))?$');

static AppVersionModel? tryParse(String? raw) { /* missing parts = 0, pre-release ignored */ }

bool isOlderThan(AppVersionModel other) {
  final byRelease = _compareRelease(other);      // major, minor, patch
  if (byRelease != 0) return byRelease < 0;
  return build != null && other.build != null && build! < other.build!;
}
```

- Installed version = `'${info.version}+${info.buildNumber}'` (skip `+` when the
  build number is empty, otherwise the parse fails).
- Build numbers compare **only when both sides have one**: writing
  `1.4.2+40` retires the early 1.4.2 builds; writing `1.4.2` never blocks any
  1.4.2 build.
- `1.10.0` > `1.9.0`: compare integers, never strings.

---

## 3) Remote Config done right

```dart
Future<void> _configure() async {
  await rc.setConfigSettings(RemoteConfigSettings(
    fetchTimeout: const Duration(seconds: 10),
    minimumFetchInterval: kDebugMode ? Duration.zero : const Duration(hours: 1),
  ));
  await rc.setDefaults({for (final p in ['ios', 'android']) ...{
    '${p}_min_supported_version': '', '${p}_latest_version': '', '${p}_store_url': ''}});
}

Future<AppUpdatePolicyModel?> fetchPolicy() async {
  try {
    await (_configured ??= _configure());          // once
    try { await rc.fetchAndActivate(); }           // offline / throttled →
    catch (e) { log(e); }                          // last ACTIVATED values stay
    final info = await PackageInfo.fromPlatform();
    ...
  } catch (e, s) { report(e, s); return null; }     // null = "don't change state"
}

Stream<void> get policyChanges => rc.onConfigUpdated
    .asyncMap((_) => rc.activate())
    .handleError((Object e) => log(e));            // realtime drops offline: log, not report
```

- Activated values persist across launches: a user who fetched "min 1.3" once
  stays gated offline. First launch ever, offline: defaults → open. Accept it;
  the backend (§7) is the only fail-closed layer.
- `null` from `fetchPolicy` keeps the cubit's current state. A failed refresh
  must not lift a block.
- Inject `FirebaseRemoteConfig`, the platform (`TargetPlatform`) and the device
  box through the constructor; tests fake all three.

---

## 4) Where the gate lives

**Forced** — an overlay in `MaterialApp.builder`'s `Stack`, topmost:

```dart
BlocSelector<AppUpdateCubit, AppUpdateState, bool>(
  selector: (s) => s.isBlocked,
  builder: (context, isUpdateRequired) => Stack(children: [
    ?child,
    Positioned.fill(child: AppBlockingLoader(...)),
    if (!isOnline) const Positioned.fill(child: NoNetworkView()),
    if (isUpdateRequired) const Positioned.fill(child: AppUpdateView()),
  ]),
)
```

- `AppUpdateView`: Stateless, full screen, icon + title + message + one
  "Update" button → `cubit.openStore()`. Wrap in `BlockSemantics` so screen
  readers cannot reach the app underneath.
- Back: the root `BackButtonDispatcher`'s `isBlocked` also returns `true` while
  `AppUpdateCubit.state.isBlocked`.
- The overlay lifts by itself if the console lowers the minimum (real-time
  update) — no restart needed.

**Optional** — a confirm dialog, shown by a root `BlocListener` on the
navigator's context, at most once per run, only when a shell route is on the
stack (not over splash, sign-in or onboarding):

```dart
// cubit
void _offerOptionalUpdate() {           // called after every check AND on every route change
  if (_hasOfferedThisRun || state.requirement != AppUpdateRequirement.optional) return;
  if (!_isShellOpen() || _service.dismissedVersion == '${_policy!.latest}') return;
  _hasOfferedThisRun = true;
  emit(state.copyWith(isOptionalOfferPending: true));
}
Future<void> answerOptionalUpdate({required bool update}) async { ... } // Later → persist latest

// launcher (root listener calls it with navigatorKey.currentContext)
await WidgetsBinding.instance.endOfFrame;   // the shell's replaceAll has landed
if (!context.mounted) return;
final update = await AppConfirmDialog.show(...);
await cubit.answerOptionalUpdate(update: update ?? false);  // dismissed = Later
```

- "Later" is stored per **version** on the device box: the prompt returns when
  a newer `latest_version` is published, not on every launch.
- "Update" is not a dismissal: next cold start asks again if they didn't update.
- Route changes come from the router as a `Listenable`
  (`routeChanges: getIt<AppRouter>()`), the shell test as a closure
  (`stackData.any((r) => r.name == MainRoute.name || ...)`).

---

## 5) When the check runs

```dart
// app init, after the service locator:
getIt<AppUpdateCubit>().start();              // subscribes, then unawaited(check())
AppLifecycleListener(onResume: () => unawaited(getIt<AppUpdateCubit>().check()));
```

- `check()` is single-flight: start, resume and a config event arriving
  together make one fetch (`_pending ??= _check().whenComplete(() => _pending = null)`).
- No request in the cubit's constructor; `start()` is explicit.
- Resume is cheap: the SDK serves cached values inside `minimumFetchInterval`.

---

## 6) Opening the store

- `launchUrl(uri, mode: LaunchMode.externalApplication)` through the app's link
  launcher; return `false` when there is no URI or the launch fails.
- `https://apps.apple.com/app/id…` opens the App Store app on iOS; `market://`
  or the https Play URL work on Android. A console override (`*_store_url`)
  covers TestFlight / internal testing / regional stores.
- Google Play's native **in-app update** (`in_app_update` package, immediate /
  flexible) is an Android-only extra on top of this gate, not a replacement:
  iOS has no equivalent and the policy still has to come from somewhere.

---

## 7) Backend enforcement (fail-closed layer)

Remote Config is fail-open by design. The only gate a modified or offline-first
client cannot skip is the server:

- Client sends `X-App-Version: 1.4.2+40` and `X-App-Platform: ios|android` on
  every request (one interceptor).
- Backend compares with its own minimum and answers `426 Upgrade Required` (or
  the project's error envelope with `APP_UPDATE_REQUIRED`).
- Client: the interceptor reports it to the update cubit (add a
  `forceRequired()` that sets `required`; same overlay), never a navigation
  from the HTTP layer.
- Ask the backend developer for this as a separate item; do not ship the header
  without the server side agreeing on the code.

---

## 8) Operating it — the release order

1. Ship the new build; wait until it is **live** in both stores (iOS review,
   Play staged rollout at 100 %).
2. Raise `*_latest_version` → users get the soft prompt.
3. Only after adoption (or for a security / breaking-API reason) raise
   `*_min_supported_version` — **never above the version the store serves**,
   per platform. A minimum the store cannot satisfy locks everyone out.
4. Test in production safely with a Remote Config **condition** (app version,
   user property, a test device's installation id) before publishing to all.
5. Keep the console values in a short runbook (who may change them, and how to
   roll back: delete the value → default `''` → gate open).

---

## 9) Testing

- **Version model**: parse table (`1.4`, `v1.4.2`, `1.3.0-beta+9`, garbage →
  null, `1.2+` → null), `isOlderThan` across major/minor/patch, `1.10` vs `1.9`,
  build only when both sides have one.
- **Service**: fake `FirebaseRemoteConfig` (`extends Fake implements
  FirebaseRemoteConfig`), `PackageInfo.setMockInitialValues`, a temp Hive box.
  Cases: configured once / fetched every time, per-platform keys, store URL
  fallback per platform, console override wins, unreadable threshold ignored,
  fetch failure keeps activated values, empty build number, unsupported
  platform → null without fetching, `onConfigUpdated` activates and emits.
- **Cubit** (fake service + fake link launcher + `ValueNotifier` as route
  changes): no fetch in constructor; required / optional / none; build-number
  threshold; null policy keeps the block; real-time lowering lifts it; parallel
  checks → one fetch; optional waits for the shell and fires on a route change;
  once per run; Later persists; newer latest re-offers; never optional when
  required; `openStore` with and without a policy.
  Set the fake's policy **before** `start()`: `start()` begins a fetch that a
  following `check()` joins.
- **View**: one `testWidgets` — copy renders, button opens the store.
- An architecture test listing which `common/` files may import feature code
  needs the composition root that wires the back button.

---

## 10) Anti-patterns (each one found in a real codebase)

- Remote Config with `setDefaults` and no `fetchAndActivate` anywhere → the gate
  never fires.
- `version.split('.').map(int.parse)` with a fixed 3-part loop → `1.2` or
  `1.3.0-beta` throws, the `catch` returns null, the gate silently disappears.
- `force_update_required: bool` + one `minimum_app_version` → no way to suggest
  without forcing; the bool and the version drift apart.
- A single `update_message_tr` shown in every language.
- Forced dialog whose "Update" button cannot open the store, reopening itself
  in a loop; `barrierDismissible: false` mistaken for "can't be dismissed".
- Check only at splash, behind a fixed `Future.delayed(2s)`.
- Service that hides `RemoteConfig.instance` / `PackageInfo.fromPlatform()`
  inside despite an interface → untestable, no tests.
- Gate implemented as a route pushed from splash → a deep link or `replaceAll`
  replaces it.

---

## Self-check

- [ ] Per-platform `min_supported_version` + `latest_version` (+ optional store URL), empty defaults.
- [ ] `fetchAndActivate` on each check, `onConfigUpdated` listened, fetch timeout set.
- [ ] Tolerant parse; unreadable value reported once, gate open.
- [ ] Forced gate is a root overlay, topmost, `BlockSemantics`, Android back swallowed.
- [ ] Update button opens the store; store URL falls back per platform.
- [ ] Check runs in the background at init, on resume and on config update; single-flight.
- [ ] Optional prompt: shell only, once per run, Later per version, never over a forced gate.
- [ ] Copy in every locale file; no remote message text.
- [ ] Cubit tested with fakes; service tested with a fake Remote Config.
- [ ] Release order (§8) written down for whoever edits the console.
