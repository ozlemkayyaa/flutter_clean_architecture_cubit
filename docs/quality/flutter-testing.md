---
name: flutter-testing
description: >-
  Write and maintain tests for a Flutter app built on Cubit + Repository +
  get_it: what to test per layer, hand-written shared fakes, cubit tests
  (races, session reset, injected clock), view tests on a real router stack,
  and convention-pinning tests that keep architecture rules from regressing
  (RTL, translation parity, import boundaries). Use when adding a feature or
  fix that needs a test, when asked to "test yaz", "bu cubit'i test et",
  "add tests", when a test hangs or is flaky, when a test passes alone but
  fails in the full suite, when reviewing test quality, when a refactor
  deletes code whose tests and fakes must go with it, or when the suite runs
  on hottest (files share warm workers, so tests must not leak global state).
  Companion to flutter-clean-architecture, flutter-refactor, flutter-code-audit.
---

# Flutter Testing — what to test, how to fake, how to keep rules pinned

Tests exist to let the next change be made without fear. A test that only
restates a getter, or that passes whatever the code does, costs maintenance and
buys nothing. Prefer few tests on decisions over many tests on plumbing.

The project's `CLAUDE.md`, its `test/support/` folder and its existing tests
outrank this document. Read them first and copy their shape.

---

## Step 0 — Discovery

| Need | Look for |
|---|---|
| Test runner | the commands in `CLAUDE.md` and the CI test step: `flutter test` (a fresh process per file) or `hottest` (files share warm workers: section 7 applies) |
| Global test setup | `test/flutter_test_config.dart` (`testExecutable` wraps every file; anything that must be re-applied per file goes in a `setUpAll` inside it, see section 7) |
| Shared fakes and builders | `test/support/<domain>_fakes.dart` |
| View harness | `test/support/view_test_harness.dart` (router + providers + fonts + translations) |
| HTTP fake | `test/support/fake_http_adapter.dart` (Dio `HttpClientAdapter`) |
| Storage setup | `test/support/hive_test_setup.dart` or equivalent |
| Convention pins | tests under `test/common/` that scan files or pump RTL |
| Live contract tests | a separate folder (`test/live/`) that is never part of the default run |
| Mocking library | check `dev_dependencies`. If there is none, the project uses hand-written fakes: do not add one |

Test names follow the project's language (Turkish in the reference project) and
read as behaviour: `'kurucu istek atmaz; load iki listenin ilk sayfasını çeker'`.

---

## 1) What to test, in priority order

1. **Pure logic.** Extensions, validators, formatters, date and money helpers,
   scheduling or pricing rules on models. Cheapest, most stable, highest yield.
2. **Wire parsing.** `fromMap` on a real response fixture, plus the hostile
   cases the backend actually produces: number sent as text, missing optional
   field, unknown enum value, one broken item in a list, empty list, 204.
   One test per tolerance rule the model claims to have.
3. **Repository mapping.** Datasource failure becomes `ErrorDataResult` with the
   backend `errorCode` intact; success with a null body is an error; anything
   the repository composes (two calls, paging, cache invalidation).
4. **Cubit behaviour.** See section 3.
5. **Network plumbing.** Auth refresh (single flight, replay, logout while
   refreshing), retry policy, cache, request building. Use the HTTP fake
   adapter, not a live server.
6. **View flows.** Only flows where wiring is the risk: a route opens with the
   right arguments, a submit locks the screen and lands on the right route, an
   empty or error state renders. Not pixel layout.
7. **Convention pins.** Section 5.

Skip: getters that return a field, constants, generated code, `copyWith` in
isolation, a widget's static layout.

---

## 2) Fakes

- **One fake per repository, in `test/support/`, shared by every test.** When a
  second test file needs the same repository, extend the shared fake instead of
  writing another. Five private fakes of one repository drift apart and all
  break on the next interface change. Share the class, not an instance: build
  the fake in `setUp` or in the test. A mutable top-level instance in
  `test/support/` carries its recorded calls into the next file when files
  share a process (section 7); immutable model constants are fine.
- A fake is a plain class implementing the repository interface with:
  settable results (`bookingsResult = SuccessDataResult(...)`), recorded calls
  (`queries`, `deletedIds`) for assertions, and optional `Completer`s when a
  test must control ordering.
- **Model builders with defaults** live beside the fake
  (`boardResponse({int id = 1, String boardName = 'Alps'})`) so a test states
  only what it cares about.
- Fakes return `DataResult` / `Result` exactly like the real repository. A fake
  that throws tests a path production never takes.
- No network, no platform channel, no real timer, no real file in a unit test.
  Time comes from an injected clock (`clock: () => fixedNow`); a class or
  extension that calls `DateTime.now()` directly ("2 hours ago", "Yesterday")
  cannot be tested at a date boundary, so add an optional `now` parameter.
- Localization in non-widget tests: with easy_localization, when nothing is
  loaded `.tr()` returns the raw key and `.plural()` throws
  (`LateInitializationError: _locale`). "Nothing is loaded" only holds in a
  fresh process: when files share one, an earlier file may have loaded the
  real translations or another language. So a file that reads translated text
  loads what it needs in its own `setUpAll` (one shared
  `loadTestTranslations()`: static `Localization.load` with the real JSON),
  and expectations compare against the same getter the code uses
  (`AppStrings.x`), never a raw key or an English literal. A model that moves
  from string concatenation to a plural key breaks every cubit test that
  builds it without loading.
- Re-pumping the same `EasyLocalization` widget with another `startLocale`
  keeps the old locale (the state is reused); pump an empty widget in between.
- easy_localization keeps the language in statics (`Localization.instance`,
  the controller's saved locale, the `SharedPreferences` singleton). A file
  that switches to another language switches back to the base locale in
  `tearDownAll`, or the next file in the same process starts in that language.
- Debounce and throttle durations are constructor parameters with production
  defaults, so tests run under `fakeAsync` and advance time instead of waiting
  400 ms of wall clock per case.
- When production code is deleted, its fake, builders and tests are deleted in
  the same change. A getter that only tests read is dead: remove both.

---

## 3) Cubit tests

The cases worth writing for almost every cubit:

- **Constructor makes no request.** Build the cubit, assert the fake recorded
  nothing, then call `load()`.
- **Load success and load failure.** Failure sets the error field and clears
  the loading flag; a later success clears the error.
- **Action outcome is the return value.** `expect(await cubit.delete(1), isNull)`
  on success, the message on failure, and state rolled back after a failed
  optimistic update.
- **Stale response loses.** Start request A (held by a `Completer`), start B,
  complete B, then A: state must reflect B.
- **Session reset.** For an app-lifetime cubit: start a load, call
  `resetSession()`, complete the load: state stays empty and the next `load()`
  issues a fresh request.
- **Closed cubit.** Start a load, `close()`, complete the load: no `StateError`.
- **Paging.** Next page appends, the end stops requests, a failed page keeps
  what is loaded, a refresh while paging does not interleave.
- **Draft and session brackets.** `beginX` seeds from the model, `applyX`
  commits, `endX` clears controllers and the session field.

Assert on `cubit.state` after awaiting the method. Reach for `bloc_test` or
stream expectations only when the sequence of intermediate states is itself the
requirement.

---

## 4) View tests

Use the project's harness. In the reference project that is:

```dart
setUpAll(prepareViewTests);          // fonts + translations, once per file

final router = ViewTestRouter(
  initial: BoardsRoute.page,
  pages: [BoardFormRoute.page],      // really rendered
  markers: [TripDetailRoute.name],   // exist by name only
);
await pumpRoutedView(
  tester,
  router: router,
  providers: [BlocProvider<BoardsCubit>.value(value: cubit)],
  blockingLoader: BlockingLoaderCubit(),
);
```

Principles behind it, to rebuild in a project that lacks one:

- Run the real view on a **real router stack**. Destinations the test does not
  care about are marker pages registered by name, so the test asserts
  `router.stackNames` without building the destination's dependencies.
- Provide the app-root layers the view relies on (blocking loader overlay,
  keyboard observer) so "a submit locks the screen" is observable.
- Fix the surface size and device pixel ratio, and reset them in `addTearDown`.
- Load the app font and the real translation files, so `find.text(AppStrings.x)`
  finds what the user sees. A loaded font stays loaded for the rest of the
  process (fonts cannot be unloaded), so every file that measures text
  (overflow, ellipsis, line count, widths) loads the font itself; never write a
  test that relies on the font being absent.
- Find by text the user reads or by `Key`, not by widget type deep in the tree.

---

## 5) Convention-pinning tests

A rule that lives only in a document regresses. When a rule can be checked
mechanically, pin it with a test that fails with the offending file names.

Kinds that pay for themselves:

- **Translation parity.** Every key in the base locale exists in every other
  locale (allowing locale-only plural forms). Reference:
  `test/common/translations_parity_test.dart`.
- **RTL behaviour.** Pump shared widgets under `TextDirection.rtl` and assert
  geometry: directional icons mirror, sliders and switches flip, media
  timelines and Latin wordmarks stay LTR. Reference:
  `test/common/widgets/rtl_layout_test.dart`.
- **Import boundaries.** A test that reads `lib/` and fails on forbidden
  imports:

```dart
test('presentation datasource import etmez', () {
  final offenders = Directory('lib/app/features/presentation')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .where((file) => file.readAsStringSync().contains('/data/datasources/'))
      .map((file) => file.path)
      .toList();
  expect(offenders, isEmpty, reason: offenders.join('\n'));
});
```

  The same shape pins: `core/` does not import `app/`; `common/` does not
  import a feature; a feature's `cubit/` folder holds exactly one cubit file and
  one state file; no `class _X extends StatelessWidget` under features; no raw
  `Color(0x` outside the colors file; no `Navigator.of(` where the project uses
  a router.
- **Registry completeness.** Every app-lifetime cubit that holds per-user data
  appears in the session reset list; every route in the router is pushed
  somewhere or listed as a known entry point.

Add a pin when an audit finds the same violation class twice, and for every
rule that holds at **zero** violations today: that is when a pin costs nothing.
Keep an explicit allow-list inside the test for deliberate exceptions, each with
its reason. Put them together in one file (`test/architecture/conventions_test.dart`)
so the rule set is readable in one place.

Repositories deserve tests once logic moves down from cubits into them
(fetch-all-pages, multi-PATCH saves, entity resolution): test them through the
HTTP fake adapter, not by faking the datasource, so the real converter runs.

---

## 6) Hangs and flakes — known causes

- **`pumpAndSettle` never returns**: an infinite animation is on screen
  (shimmer, spinner, looping video placeholder). Pump a fixed duration instead,
  or use the harness flag that skips settling.
- **Awaiting inside `testWidgets` never completes**: the future was created
  outside the test's fake-async zone. A cubit built in `setUp` that stores an
  already-completed `Future.value()` in a field, then awaited in the test body,
  hangs. Build such objects inside the test, or do not cache ready futures in
  fields.
- **Real I/O under the fake clock**: loading translations or fonts from disk
  inside `testWidgets` stalls. Load once in `setUpAll` and serve from memory
  (a memory asset loader for the localization package).
- **Localization package warnings flood the output**: silence its logger in
  `flutter_test_config.dart` (in a `setUpAll` there, so it is re-applied per
  file under hottest), restore warning level in the view harness.
- **A pushed route's future never completes** when that page is later
  *replaced*. Code after `await router.push(...)` will not run in that path, in
  tests or production. Assert on the stack, and do not hang cleanup on it.
- **`maybePop` then `showDialog` in the same frame**: the dialog route cancels
  the pending pop. Pop synchronously and wait a frame before showing.
- **Order dependence**: static caches, singletons and `getIt` registrations
  leaking between tests. Reset them in `setUp` / `tearDown`; never rely on test
  or file order. Passes alone but fails in the suite (or the reverse): see
  section 7.
- **Surface size leaks**: set `tester.view.physicalSize` without
  `addTearDown(tester.view.reset)` and a later test lays out differently.

---

## 7) Shared-isolate runners (hottest)

`flutter test` starts a fresh process for every file, which hides state one
file leaves for the next. `hottest` runs files one after another in warm
workers. Between files it resets only Flutter's view and platform values (view
size and pixel ratio, locale, text scale, brightness, surface size, image
cache, platform override, time dilation); between tests of one file it resets
nothing. Everything else carries over to the next file in the same worker:

- static fields and top-level variables of the app and of `test/support/`,
  `getIt` registrations, in-memory caches;
- easy_localization's loaded translations and language (section 2);
- loaded fonts (section 4);
- Hive: the `Hive.init` path and every box still open, looked up by name;
- `HttpOverrides.global`, logger and crash-reporter singletons;
- timers, stream subscriptions and cubits a test never closed.

Rules, which also hold under `flutter test`, so a suite written this way passes
on both:

- A file sets up every piece of global state it reads in its own `setUpAll` /
  `setUp`, and undoes what it changes in `tearDown` / `tearDownAll` /
  `addTearDown`. Never rely on a default an earlier file may have changed.
- `main()` only declares tests. hottest runs the `main()` of every file before
  the first test (and again after each hot reload under `--watch`), so a side
  effect there lands long before its tests run. Side effects go in `setUp*`.
- `testExecutable` in `flutter_test_config.dart` runs the same way, once while
  all files are declared. What must be re-applied per file (silencing a
  logger, clearing a reporter) goes in a `setUpAll` inside it.
- Storage tests close Hive in `tearDownAll`, and the shared storage helper
  calls `Hive.close()` before `Hive.init`, so no box from an earlier file is
  handed back.
- Never assign `HttpOverrides.global`: it outlives the file and removes the
  runner's network guard for every later file. Use `HttpOverrides.runZoned`.
  hottest blocks the network by default (`--allow-network` lifts it).
- Unregister in `tearDown` what a test registered in `getIt`.

Reading a run:

- hottest replays a failing test in a fresh worker. When it passes there the
  run stays green, the test is reported flaky and the test that ran before it
  is named. That is a leak, not a pass: report both names and fix it.
- Diagnose with `hottest --check-static-state` (static fields changed across
  the suite), `--test-randomize-ordering-seed=random` (shakes the order) and
  `--isolate-files` (a fresh worker per file: passing there confirms a leak).
- Files that never initialize the test binding (plain Dart tests) run in
  workers apart from widget tests, so most leaks are between widget tests.
- Output of passing tests is not printed.

Commands that differ from `flutter test`: `--name` matches a plain substring,
not a regex; there is no `--plain-name`, `--reporter`, `--timeout` or
`--update-goldens`, so goldens are regenerated with
`flutter test --update-goldens --tags golden`. `--exclude-tags`, `--tags`,
sharding, `--dart-define`, `--coverage` and file reporters work as in
`flutter test`.

---

## 8) Live contract tests

Tests that call the real backend check the contract, not the app. Keep them in
their own folder, excluded from the default run, read-only, and using a real
test account supplied through the environment. Run them with `flutter test`
(hottest blocks the network unless given `--allow-network`). Never probe
authentication or OTP endpoints with invented credentials or tokens: rate
limiting and IP blocks are real and affect the whole team. Never commit
captured responses that contain tokens or personal data.

---

## 9) Workflow for a change

1. Find the existing test file and fakes for the area. Extend them.
2. Bug fix: write the failing test first, at the lowest layer that shows the
   bug, then fix.
3. Feature: tests from section 1 in priority order, stopping where the next
   test would only restate the implementation.
4. Refactor: tests must pass unchanged. A test that needed editing means either
   behaviour changed (stop) or the test was coupled to structure (loosen it).
5. Run the touched files with the project's runner (`hottest
   path/to/file_test.dart`, or `hottest --watch --name=...` while iterating;
   `flutter test path/to/file_test.dart` where the project has no hottest),
   then the full suite before handing over. Report failures with their output,
   and under hottest every test it reports flaky; never delete or skip a
   failing test to get green.

## Self-check

- [ ] Fakes are shared from `test/support/`; none re-declared in the test file.
- [ ] No real time, network, platform channel or disk in unit tests.
- [ ] Each test would fail if the behaviour it names broke.
- [ ] Race, reset and closed-cubit cases covered for async cubit methods.
- [ ] Deleted code took its tests, fakes and builders with it.
- [ ] A rule violated twice got a pinning test.
- [ ] Each file sets up the global state it reads (translations, fonts,
      storage, `getIt`) and undoes what it changes; nothing in `main()` but
      declarations.
- [ ] Full suite run, result reported as it is, including any test hottest
      reported flaky and the test that ran before it.
