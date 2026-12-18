---
name: flutter-lifecycle-safety
description: >-
  Find and fix memory leaks, resource-lifecycle bugs and async races in a
  Flutter app built on Cubit + get_it + auto_route: undisposed controllers and
  subscriptions, emits after close, stale responses winning, app-lifetime
  singletons leaking one account's data into the next, native media players
  and camera left open, begin/end sessions skipped, BuildContext used after an
  await, unbounded caches and temp files. Use when asked about "memory leak",
  "bellek sızıntısı", "uygulama ısınıyor / yavaşlıyor", "logout sonrası eski
  veri görünüyor", "Bad state: Cannot emit new states after calling close",
  "setState() called after dispose", black or frozen video, or when reviewing a
  cubit, a stateful widget, a media feature or the session/logout path.
  Companion to flutter-clean-architecture, flutter-testing, flutter-code-audit.
---

# Flutter Lifecycle Safety — leaks, races and session bleed

Most "memory leaks" in a Cubit app are not lost bytes; they are **things that
outlive the screen that started them**: a subscription still firing, a native
player still decoding, a response landing in the next user's state. Read every
resource as a question: *who creates it, who ends it, and what happens if the
ending never comes?*

The project's `CLAUDE.md` and its existing patterns outrank this document.

---

## 1) The owner table

Every long-lived thing has exactly one owner who releases it.

| Resource | Owner | Released in |
|---|---|---|
| `StreamSubscription`, `Timer`, `Debouncer` | the cubit / service that started it | `close()` / `dispose()` / `resetSession()` |
| `TextEditingController`, `FocusNode`, `ScrollController`, `PageController` used by a route | the feature cubit (field) | `close()` |
| `AnimationController`, internal `PageController`, `OverlayEntry`, `LayerLink` follower | the self-contained `StatefulWidget` | `dispose()` |
| `StreamController` exposed by a repository / manager | the repository (app lifetime) | never closed, but **broadcast** and with no per-user buffered state |
| Video player, camera controller, audio session | a pool or the feature cubit | when not visible / on `close()` / on app pause |
| `AppLifecycleListener`, `WidgetsBindingObserver` | whoever registered it | `dispose()` / `close()` |
| Temp files (renders, captures, thumbnails) | the flow that produced them | on success, on `close()`, plus a cold-start sweep |
| Route-scoped cubit | `BlocProvider(create:)` | automatic on pop |
| Cubit handed to a pushed route as an argument | **the route** (a `BlocProvider(create:)` inside the route, or the route view's dispose) | when the route is removed, however it is removed. Not by code after `await push()`: a page removed by `replace`/`replaceAll` never completes that future |
| `AppLifecycleListener` / binding observer in an app-lifetime service | the service (stored field) | its `dispose()`, even if production never calls it (tests and hot restart do) |

Red flags when reading code:
- A controller **created in `build`**, or a `TextEditingController(text: ...)`
  passed inline into a widget tree.
- `.listen(` whose result is not stored in a field.
- `addListener` with no matching `removeListener`.
- A `getIt<SomeCubit>()` for a **factory** cubit outside `BlocProvider(create:)`
  with no `close()` on the way out.
- A `Timer.periodic` without a stored handle.
- A `StatefulWidget` whose controller depends on a constructor parameter but
  has no `didUpdateWidget`.

Lints that catch part of this for free: `cancel_subscriptions`, `close_sinks`,
`unawaited_futures` / `discarded_futures`, `use_build_context_synchronously`.

---

## 2) Async races in cubits

After every `await`, assume three things may have changed.

**The cubit was closed** (route-scoped cubits): `emit` throws.

```dart
final result = await _repository.fetch();
if (isClosed) return;
```

**A newer request started** (search as you type, tab or filter change, refresh
while paging): the older response must not win.

```dart
int _request = 0;

// Aramayı çalıştırır; daha yeni bir arama başladıysa sonucu atar.
Future<void> search(String query) async {
  final request = ++_request;
  final result = await _repository.search(query);
  if (isClosed || request != _request) return;
  emit(...);
}
```

**The session changed** (app-lifetime singleton cubits). A singleton never
closes, so `isClosed` protects nothing; logout + quick login means the previous
account's response lands in the new account's state.

```dart
int _session = 0;
Future<void>? _loading;

// Listeyi bir kez yükler; aynı anda gelen çağrılar aynı isteği bekler.
Future<void> ensureLoaded() => _loading ??= _load();

// İlk sayfayı çeker; oturum değiştiyse sonucu atar.
Future<void> _load() async {
  final session = _session;
  try {
    final result = await _repository.fetchFirstPage();
    if (session != _session) return;
    emit(...);
  } finally {
    if (session == _session) _loading = null;
  }
}

@override
// Oturumu sıfırlar; uçuştaki yanıtlar geçersiz sayılır.
void resetSession() {
  _session++;
  _loading = null;
  emit(const BoardsState());
}
```

Other race shapes:
- **Loading flags on every exit path.** `isLoadingMore = true` before the
  request, `false` on success **and** failure, or paging locks forever.
- **Optimistic update with rollback.** Keep the old value, emit the new one,
  restore on failure.
- **Debounced work flushed on close.** A pending "mark as read" timer that is
  simply cancelled in `close()` loses the last read; fire it (without awaiting)
  before cancelling.
- **Countdowns from an end time.** A timer that decrements a counter each
  second stops while the app is in background; compute remaining time from a
  stored deadline.
- **Server time for deadlines.** Payment windows and expiries come from the
  server's timestamp, not `DateTime.now()`.

---

## 3) Session bleed (logout / account switch)

The most damaging "leak" is per-user data surviving logout.

- Keep one **reset registry** (`SessionManager.resetAll()` over a list of
  `Resettable`s) next to the singleton registrations.
- Everything app-lifetime that holds per-user data implements the reset
  contract: singleton cubits, managers (inbox counts, presence, current
  account), repositories with caches, onboarding / sign-up drafts holding
  tokens.
- `resetSession()` restores the initial state, clears controllers, cancels
  timers, bumps the session counter, drops **every** single-flight future
  (`_loading`, `_refreshing`, the auth repository's in-flight refresh). A
  future left in place makes the next session's first call join the previous
  session's request, whose result the counter then discards: the refresh
  silently does nothing. It does not start a new load.
- Once reset nulls a single-flight future, its `whenComplete` must clear the
  field only if it still holds **that** future
  (`if (identical(_loading, loading)) _loading = null;`). A plain
  `whenComplete(() => _loading = null)` on the old request wipes the new
  session's in-flight future, and the next caller starts a duplicate request.
- An optimistic toggle that can be tapped twice needs an edit counter per
  field and the last server-confirmed value: only the latest edit writes the
  screen, and a failure rolls back to the confirmed value. Rolling back to the
  value seen before this tap restores the other tap's optimistic value.
- Rolling back a failed optimistic remove re-inserts only the removed item
  into the **current** list. Writing back a snapshot from before the await
  deletes pages loaded meanwhile, or the previous account's list after logout.
- **Every await in a singleton checks the session counter, not only `load()`.**
  A counter checked in one method and forgotten in the save / prefs / patch
  methods next to it is the most common half-fix.
- The reset fan-out isolates each participant: `try` per `resetSession()` with
  a crash report, and the shared cleanup (image cache, HTTP cache) in
  `finally`. One throwing reset must not leave the rest holding the previous
  account's data.
- Optimistic removals roll back by **re-inserting the removed item into the
  current list**, never by restoring a snapshot taken before the request:
  the snapshot erases pages loaded meanwhile and, after a logout, writes the old
  account's list into the new session.
- Outside the cubits, logout also clears: HTTP response cache, private-image
  disk cache, WebView cookies, push token (delete the FCM token when the
  unregister request cannot reach the server), user-scoped "recent" boxes or
  keys them by account id, socket connection and its listeners.
- Audit it: list every `registerLazySingleton` / `registerSingleton` and every
  `static` mutable field; each one that can hold user data is either in the
  reset list or explains why not.
- Test it (see `flutter-testing`): start a load, reset, complete the load,
  assert the state stayed empty.

---

## 4) Navigation-held resources

Router setup, session-end routing and links: `flutter-navigation`. This section covers only what navigation leaks.

- **Session brackets** (`beginX` before push, `endX` after) go through one
  helper with `try/finally` so a throwing push still ends the session:

  ```dart
  Future<T?> pushSession<T>({required VoidCallback begin, required PageRouteInfo route, required VoidCallback end}) async {
    begin();
    try {
      return await push<T>(route);
    } finally {
      end();
    }
  }
  ```

- **A replaced route's push future never completes** (auto_route). Cleanup
  that waits on it never runs. Do not `replace` a page that was opened with a
  bracketed push; or move the cleanup to the replacing flow.
- **Cubits for a pushed capability** (report, find friends, share) are owned by
  the route: create them in the route's `BlocProvider(create:)`. `await push();
  cubit.close()` (even in `finally`) leaks whenever the stack is replaced, e.g. a
  logout `replaceAll`, and takes the cubit's controllers and repository
  subscriptions with it.
- **`BuildContext` after an await**: `if (!context.mounted) return;` before any
  use. Read the cubits and router you need **before** the first await, then
  use those references.
- **Blocking loader and back gesture.** A screen lock that only blocks touches
  still lets Android back pop the route; code after the await then runs against
  a disposed screen. Block pops while the loader is active.

---

## 5) Media and native resources

Native players, decoders and cameras are the real memory in a video app, and
Android has a hard decoder limit (often 8–16 instances across the system).

- **Pools.** A feed keeps a small window of players (current ± 1). When the
  feed is not visible (another tab, a pushed route on top, app paused) the pool
  keeps at most the current player paused and **disposes** the neighbours.
  Panel or account switch clears user pools entirely.
- **Starts invisible.** A pool starts in "not visible" and becomes visible when
  its view reports it; the visibility widget reports "not visible" in its own
  `dispose`. Otherwise the first video plays with sound behind a splash.
- **Dispose does not wait forever.** `dispose()` that awaits initialization
  must race it with a timeout; a source that never loads otherwise holds a
  native player for the session.
- **Lifecycle.** Camera and recording stop and release in `onHide`/`paused`
  and are recreated in `onShow`/`resumed` (`AppLifecycleListener`). **Every**
  camera state change (hide, show, flip, lens or resolution switch) goes through
  one serial future chain; a flip that bypasses it can reopen the camera after
  the app went to background.
- **Native calls get timeouts.** Video render, metadata reads, GPS fixes and
  codec work are awaited with an explicit `.timeout()` (scaled to clip length
  for renders). Behind a blocking loader, a hung plugin call is a frozen app.
  `Future.timeout` only stops waiting: when the plugin has a task id, cancel
  the native job on timeout and delete its partial output file. A GPS fix
  that times out falls back to the last known position before failing.
- **Startup never hangs on local storage.** A box that fails to open before
  `runApp` leaves the user on the native splash for good. A box whose content
  can be rebuilt (preferences, recents, caches, even the session: the user
  signs in again) is deleted from disk and opened once more, with a report.
  If bootstrap still throws, `main` catches it and calls `runApp` with a
  plain localized error app that asks the user to reopen. It has no retry
  button: half-initialised Firebase and DI cannot be set up twice in one
  process.
- **Keys.** Feed pages carry `ValueKey(itemId)` so a removed item does not hand
  its player or carousel position to the next one.
- **Hot restart** does not kill native players; ghost audio after a restart in
  development is not a production leak.

---

## 6) Caches, files and growth

- Every in-memory `Map` / `Set` / `List` on a singleton is bounded (size cap,
  LRU, TTL) or cleared per session. "Remember everything we have seen" grows
  for the whole session.
- Disk caches trim off the UI isolate (`Isolate.run` / `compute`), never with
  `statSync` loops during startup.
- Network fetches for caches have a timeout **that aborts the request**
  (`HttpClientRequest.abort()`, a Dio `CancelToken`), not only `Future.timeout`,
  which abandons the future while the socket keeps streaming; a retry then runs
  a second download in parallel. A hung request held in a `_pending[url]` map
  pins its placeholder forever.
- A cache's `clear()` invalidates writers still in flight (generation counter
  checked before the write, `_pending` cleared). Otherwise a download that
  finishes after logout recreates the cache with the previous account's files.
- Disk caches trim during the session too (on background, or every N writes),
  not only at cold start.
- Temp files: delete intermediates when the flow ends (trim frames on
  `close()`, renders not published), name everything you create with an app
  prefix, and sweep that prefix on cold start as a safety net. Files the
  published item still plays from stay until the next cold start.
- Images decode at display size (`cacheWidth` / thumbnail variant); a grid of
  full-resolution decodes is the most common memory spike in practice.

---

## 7) Audit procedure

1. **Enumerate** (adjust paths):
   ```bash
   rg -n "StreamSubscription|\.listen\(|Timer(\.periodic)?\(|addListener\(" lib
   rg -n "(TextEditing|Scroll|Page|Animation)Controller\(|FocusNode\(" lib
   rg -n "registerLazySingleton|registerSingleton" lib/app/common/get_it
   rg -n "await .*;\s*$" -A2 lib/app/features/presentation/**/cubit | rg -B2 "emit\("
   rg -n "getIt<\w+Cubit>\(\)" lib --glob '!**/get_it/**'
   ```
2. **For each hit, read the file** and fill the owner table: created where,
   released where, what if never released.
3. **Walk the logout path** end to end and list what survives.
4. **Walk one media flow** (open feed → open detail → back → switch tab →
   background → foreground) and count live players / cameras.
5. **Report** each finding as: severity, file:line, what outlives what, fix,
   verified or probable. P1 = cross-account data, crash, or native-resource
   exhaustion in normal use.
6. **Fix with tests** for races and resets; leaks in widgets are fixed by
   moving ownership, not by adding guards.

## Self-check

- [ ] Every subscription / timer / controller / listener has a release site.
- [ ] Every `await` before `emit` is guarded; superseded requests dropped; loading flags cleared on all paths.
- [ ] Every app-lifetime holder of user data is in the reset list; every await in it checks the session counter; reset nulls all single-flight futures; the fan-out is isolated per participant; logout clears caches, cookies, push token, socket.
- [ ] Optimistic rollbacks re-insert into current state, not a stale snapshot.
- [ ] Session brackets use `try/finally`; cubits passed to routes are owned by the route; context checked after awaits.
- [ ] Native plugin calls have timeouts; camera changes serialized; cache downloads abortable and invalidated by `clear()`.
- [ ] Media pools bounded and released when hidden; camera follows app lifecycle; dispose cannot hang.
- [ ] Caches bounded; disk work off the UI isolate; temp files cleaned by their flow.
