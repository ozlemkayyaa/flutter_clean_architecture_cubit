---
name: flutter-refactor
description: >-
  Audit and refactor an existing Flutter feature to match the owner's
  architecture mentality. Use when the user points at a feature, folder or file
  and asks to refactor, clean up, review or restructure it ("düzenle",
  "refactor et", "bu feature'ı incele/düzelt"), make it an exemplar, or fix
  view/cubit/widget convention violations. Fixes: *Screen wrappers, private
  widget classes, build* methods, too many params (missing models),
  ChangeNotifier/ValueNotifier or second-cubit state, UI calls in a cubit,
  orchestration inlined in the view (belongs in a *_view_mixin), enum mappings
  in the view, laundered magic numbers, stubbed empty/error states. Also covers
  repo-wide mechanical passes pinned by a test, slimming an oversized cubit,
  de-duplicating copied helpers, and removing dead code and retired mocks.
  Companion to flutter-clean-architecture, flutter-widget-architecture,
  flutter-lifecycle-safety, flutter-testing, flutter-code-audit, figma-to-flutter.
---

# Flutter Refactor — feature audit & cleanup

You are refactoring an EXISTING Flutter feature to match the owner's hard-won
conventions. The goal is an **exemplar feature** that reads cleanly and that every
later feature can copy. Behavior must not change; only structure.

This skill is the *operational* companion to `flutter-clean-architecture`,
`flutter-widget-architecture`, `flutter-lifecycle-safety` and `figma-to-flutter`.
Read those for the patterns; read THIS for how to audit & fix a feature. For a
whole-project review that produces a findings report, use `flutter-code-audit`.

---

## 🔴 Before you touch anything

1. **Load the project's rules first.** Read the project's `CLAUDE.md`, any
   architecture document it points to, and the saved project memory / feedback
   notes if the environment has them (conventions for views and widgets, the
   design-token reality, feature placement, comment policy, the real stack).
   These encode feedback the owner has given across MANY sessions. Treat them as
   binding. **Precedence when sources disagree: `CLAUDE.md` → saved feedback →
   this skill.** If a rule here contradicts the project, follow the project and
   tell the owner the skill is stale.
2. **Read the latest audit and its decisions.** If the project has an audit
   report or a decisions list, read the decisions first: items the owner ruled
   "stays as it is" are not refactored and not proposed again.
3. **Read the WHOLE feature before changing one line.** View(s), cubit + state,
   models, enums, widgets, mixin(s), and its tests. Map what each does.
4. **Preserve behavior.** A refactor that changes what the screen does is a bug.
   After every batch: `flutter analyze` clean; the feature's tests pass
   unchanged; if routes/codegen touched, run
   `dart run build_runner build --delete-conflicting-outputs`.
5. **Reuse, never duplicate.** Before extracting a widget/helper, search
   `common/widgets/`, `core/extensions/`, existing enums/models. If it exists, use it.
   If a thing is now used by ≥2 features, PROMOTE it to `common/` (move + update imports).
6. **Check who else is in these files.** `git status`, `git branch -a`, and a
   quick `git log --all --since=2.weeks -- <path>`: another branch (a teammate,
   an intern's task branch, a parallel session) refactoring the same files turns
   a clean refactor into a merge conflict. Coordinate or pick another target.
7. **Format only what you touch.** Running the formatter over the repository
   buries the refactor in unrelated diff.

---

## The mentality (what "good" looks like)

- **View = flat top-to-bottom flow.** Reading `build` top to bottom, you see every
  component of the design, in screen order. Logic is elsewhere; the tree is here.
- **Cubit owns state & async.** Controllers (`TextEditingController`, `FocusNode`,
  `ScrollController`, `AnimationController`) live as fields on a Cubit and are
  disposed in `close()` — never a `StatefulWidget`-just-for-a-controller at route level.
- **One feature = ONE cubit — strict.** `<feature>/cubit/` holds only
  `<feature>_cubit.dart` + its state. Transient state of an in-feature sub-UI lives in
  THAT cubit's state:
  - a filter/sort/options **sheet** → a `draftX` field + `beginXEditing` /
    `applyDraftX`; commit on "Apply", discard on dismiss; the sheet drives it via
    `BlocBuilder(bloc: cubit)`.
  - a **form / detail view inside the feature** (`BoardFormView` in `boards/`) → a
    session field (`BoardsState.formSession`) + `beginX` / `endX`; the mixin's route
    opener calls `beginX` BEFORE the push and `endX` AFTER it returns
    (`context.router.pushSession(begin:, route:, end:)`). Form controllers are `final`
    fields on the feature cubit.
  Do NOT spin up a second `XFiltersCubit` / `XFormCubit` for something that belongs to
  the feature, and NEVER a `ChangeNotifier`/`ValueNotifier`. (Owner: "the feature has
  one cubit — use it.") A **separate feature folder** (`edit_post/`, `trip_detail/`,
  `post/`) has its own single cubit, `registerFactory` + local `BlocProvider`. Shared
  route-level capabilities (comments, save, share, add collaborators) live in
  `common/interactions/`.
- **A Cubit never touches the UI.** No `BuildContext`, snackbar, dialog or navigation
  in a cubit. Load failures go into state; a user action's one-shot outcome is the
  method's return value, which the mixin turns into a snackbar. No `*Tick` field +
  listener for a one-shot result, and no network request in a cubit constructor.
- **A multi-concern cubit ⇒ scope rebuilds.** "One cubit per feature" means the feature
  cubit holds several concerns at once (feed + filter draft + report). Each sub-UI
  (sheet / section / tab) rebuilds ONLY on its slice — use `buildWhen` / `BlocSelector`
  (the filter sheet: `buildWhen: (p, c) => p.draftFilter != c.draftFilter`) so editing
  one concern doesn't rebuild the others. This is the price of the single-cubit rule.
- **Enums live in the feature's `enum/` folder, as their own file.** Never declared
  `part of` a cubit, never sitting in the `cubit/` folder. A UI tab/mode/action enum is
  a standalone `enum/<name>.dart`; presentation getters (`label`/`icon`) go on the enum.
- **UI-orchestration → a `*_view_mixin.dart`** (show-sheet-then-call-cubit, menu→nav
  `switch`, snackbar/dialog wiring — anything needing `BuildContext`). Never inline
  `_handleX`/`_openX` methods in the view. **ONE mixin per FEATURE** (a single
  `mixin/<feature>_view_mixin.dart` shared by all the feature's views), never one mixin
  per view. Precedents: `InboxViewMixin` (3 views), `DiscoverViewMixin` (`DiscoverView` +
  `ReportPostView`). User-initiated backend requests run from the mixin through the
  app's blocking loader (`context.read<BlockingLoaderCubit>().run(...)`) — no in-button
  spinner.
- **Widgets are atomic & public.** Meaningful/repeated/structural blocks are public
  widgets in their own files (atom→molecule→organism). No private widget classes, no
  `build*()` methods — the single tolerated private widget is one `_XSheetBody` inside
  a sheet file. Don't over-split (no widget for bare text).
- **Many params → a model, built via a getter on the source.** A widget with 8+ loose
  params (especially data fields) needs an Equatable model; behavior callbacks may stay
  as params. After introducing the model, expose it as a **getter on the source model**
  (e.g. `DiscoverPost.actionRailData`) so call sites pass `data: source.xData` — never
  reconstruct the model inline at each call site, especially when ≥2 features build the
  same one (discover + hotels both feed `MediaActionRailData` this way).
- **Enum presentation → on the enum** (`label`/`icon`/`color`/title mapping in the
  enum's own file), never a view `_itemFor` switch.
- **Pure helpers → extensions.** Formatters (count→"22.4K", date→label) go in
  `core/extensions`, not a private `_Formatter` class.
- **Tokens, not literals — colors included.** Colors/sizes/radii/padding/strings via
  `AppColors`/`AppSizes`/`AppBorderType`/`AppPaddingSize`/`AppStrings`/`SvgEnum`. A
  renamed literal (`static const _iconSize = 24`) is still a magic number. **Scrim /
  overlay / shadow alphas and gradient stops are magic colors too** — `Color(0x80000000)`,
  `Color(0xCC000000)`, a `BoxShadow` color — name them in `AppColors` (e.g.
  `AppColors.scrim`, `AppColors.shadowSoft`), don't inline the hex. Padding is
  `AppPaddingSize` (getter for one axis / all sides, `.value` only for mixed sides);
  one-sided horizontal padding is `start`/`end`, never `left`/`right`.
- **Real states.** Empty/error/loading are real UI (e.g. `AppEmptyState`), never a
  stubbed `SizedBox`.

---

## Audit checklist → fix (the smell table)

Scan the feature for each smell; each maps to a concrete fix.

| Smell | Fix |
|---|---|
| A separate `_XScreen`/`_Body`/`_Content` widget the view just instantiates with a wall of params | Delete it; inline its tree into the view's `build`. |
| `class _Foo extends StatelessWidget` (private widget) in a view/widget file | Single-use → inline in the tree (use `Builder` if it needs context). Meaningful/repeated → PUBLIC widget in its own file (atomic). Leave a lone `_XSheetBody` in a sheet file — that one is allowed. |
| `Widget _buildHeader()` / `_buildBody()` extract-methods | Inline into `build`. (Only orchestration is extracted — to a mixin.) |
| Widget constructor with 8+ loose params / many data fields | Introduce an Equatable model for the DATA (keep callbacks); expose it as a **getter on the source model** (`source.xData`) so call sites pass `data: source.xData` instead of rebuilding the model inline — mandatory when ≥2 call sites/features build it. |
| `ChangeNotifier`/`ValueNotifier`, OR a second `XFiltersCubit`/`XFiltersState`, for an in-feature sheet's draft/filter/sort/options state | Use the feature's SINGLE cubit: add a `draftX` field to its state + `beginXEditing`/`applyDraftX` methods; the sheet drives it via `BlocBuilder(bloc: cubit)`, "Apply" commits `draft→applied`, dismiss discards. |
| A second cubit in the feature for its own form/detail view (`XFormCubit` beside `XCubit` in the same `cubit/` folder) | Fold it into the feature cubit: a `formSession` field on the state, `beginXForm`/`endXForm` methods, controllers as `final` fields disposed in `close()`; the mixin opens the route with `pushSession(begin:, route:, end:)`. Delete the second cubit, its get_it registration and its tests. |
| `StatefulWidget` route view that exists only to own a controller / `initState` load | Make it `StatelessWidget`; the controller moves to the cubit, the load to an explicit `load()` / `beginX()` call. |
| A Cubit that takes a `BuildContext`, shows a snackbar/dialog or navigates | Return the outcome from the method (`String?` error, `bool`, small result enum) or keep it in state; the view mixin awaits it and shows the UI. |
| A `*Tick` / `lastError` / `didSucceed` state field read by a `BlocListener` just to fire once | Replace with the cubit method's return value, awaited in the mixin. |
| A network request started in a cubit constructor | Move it to an explicit `load()` / `beginX()` the view or mixin calls. |
| `result.data!` | Read `result.data` into a local and handle `null` on the failure branch. |
| A spinner inside a button for a submit / upload / delete / sign-in | Run the request from the mixin via the app's blocking loader (`BlockingLoaderCubit.run`); the button stays static. |
| `Map<…>` as a state or model field | A named-field Equatable class. |
| `EdgeInsets.only(left:/right:)`, `Positioned(left:/right:)`, `Alignment.centerLeft` for content that should mirror in RTL | `EdgeInsetsDirectional` / `onlyPadding(start:, end:)` / `PositionedDirectional` / `AlignmentDirectional`. |
| A sub-UI (sheet/section/tab) of a multi-concern feature cubit rebuilds on unrelated state changes | Add `buildWhen`/`BlocSelector` so it rebuilds only on its slice (`buildWhen: (p,c) => p.draftFilter != c.draftFilter`). The price of the one-cubit-per-feature rule. |
| An `enum` declared `part of` a cubit, in the `cubit/` folder, or in a `presentation/<feature>/model/enums/` subfolder | Consolidate into the feature's SINGLE `enum/` folder as a standalone `enum/<name>.dart` (drop any `part of`; remove `part '<name>.dart';` from the cubit; fix imports). A presentation feature has ONE `enum/` folder for all its enums; `model/enums/` is data-layer-only (serializing enums). |
| `_openSheet`/`_handleTap`/`_onX` orchestration methods inside the view | Move to the feature's SINGLE `mixin/<feature>_view_mixin.dart` (shared by all the feature's views); `class XView extends StatelessWidget with <Feature>ViewMixin`. Don't add a second per-view mixin. |
| A `_itemFor(enum)` / `switch(enum)` mapping to title/icon inside the view | Move to getters on the enum's own file (`extension XEnumX on XEnum`). |
| A private `_CountFormatter` / inline date formatting | Move to `core/extensions` (e.g. `int.compactLabel`, `DateTime.x`). |
| A bespoke `TextField`/`Container(BoxDecoration(...))` repeated or design-heavy | Promote to a themed common widget (`common/widgets/...`); bake style into the theme/widget so call sites pass only behavior + content. |
| An inlined animation (controller + transitions) likely reusable | Extract a wrapper into `common/widgets/animations/` (`visible`/`child` API) and wrap the target. Once the controller moves into the primitive, the feature widget usually drops `StatefulWidget` → `StatelessWidget` — do it. |
| A route-level `@RoutePage` view lost (or you're tempted to drop) its `const` constructor when adding a mixin | Keep `const` — auto_route generates `const XView()`, and a fieldless mixin (`with XViewMixin`) preserves it; dropping it breaks the generated `const` / forces a needless router regen. |
| A re-implementation of something already in `common/widgets` | Delete; reuse the common widget. |
| `static const double _x = 24;` (laundered magic number) | Map to a token (`AppSizes.xxLarge`, or an off-scale `AppSizes.s56`); a recurring value missing from the scale → add it to `AppSizes`. Also wrong: `static const double _iconSize = AppSizes.large;` — an alias for a token; use the token at the call site. A private const is right only for a non-size value (opacity, aspect ratio, duration) with a name that says what it is. |
| Raw color literal for a scrim/overlay/shadow/gradient (`Color(0x80000000)`, gradient stops, `BoxShadow(color: Color(0x59...))`) | Add a named `AppColors` scrim/overlay constant and reference it — an inline alpha hex is still a magic color. |
| Empty/error/loading rendered as `SizedBox`/blank | Render a real state (`AppEmptyState`, loader, message). |
| A failed load shows the **empty** state | Separate flags: failure renders error + retry, empty renders the empty state. |
| A widget/screen placed in the wrong feature | Move to the feature it semantically belongs to. |
| A state/model field missing from Equatable `props` | Add it. This is a behaviour bug (dropped rebuild), not style: fix first and add a test that two states differing only in that field are unequal. |
| `emit` after an `await` with no `isClosed` guard; a search/filter/tab request with no stale-response token | Add `if (isClosed) return;`; add a request counter compared after the await. See `flutter-lifecycle-safety`. |
| Several booleans that encode one status (`isLoading`/`isSubmitting`/`hasFailed`/`isDone`) | One enum field; getters on the state for the old names if many call sites read them. |
| A cubit calling another cubit (`getIt<OtherCubit>()`, a cubit passed into a cubit) to push a change | Repository-level change stream both subscribe to, or the mixin coordinates the two calls. |
| Top-of-view `BlocBuilder`/`BlocConsumer` with no `buildWhen`; a widget using `context.watch<XCubit>()` on the whole state | `buildWhen` on the slice it draws, `BlocSelector`, or `context.select`. |
| A long list built with `SingleChildScrollView` + `Column(children: items.map(...))` | `ListView.builder` / slivers; `ValueKey(id)` on removable items. |
| Physical `left`/`right`, an unlabelled icon button, a bare `GestureDetector` around an icon | Directional APIs; the press wrapper with `semanticLabel`. |
| A private `_toDataResult` / `_toResult` pasted into a repository | The shared result-mapper mixin (`with ApiResultMapper`). |
| The same regex / validator / number-grouping / toggle-in-set written in several cubits | One extension or helper in `core/` (`isValidEmail`, `String.digitsOnly`, `Set.toggled`), with a unit test; delete the copies. |
| Bare `as int` / `as String` / `DateTime.parse` in a model's `fromMap` | The project's tolerant readers; lists parsed per item. See `flutter-api-integration`. |
| The backend's raw `message` shown to the user | Map the error code to a localized string. |
| A mock datasource/repository whose feature now has a real one; a `Future.delayed` fake success | Delete with its registrations, models and tests in the same change; a flow with no backend is hidden, not faked. |

---

## Slimming an oversized cubit (without splitting it)

"One cubit per feature" means a busy feature's cubit grows. Past ~600 lines,
do not split it into two cubits; move **logic** down and keep **state
transitions** in the cubit.

| Block in the cubit | New home |
|---|---|
| Building a query / request model from many state fields | A getter on the state (`state.resultsQuery`) or a factory on the query model |
| "Fetch all pages", "save = these five PATCHes in order", "find this entity through three entry points" | A repository method returning one result |
| Parsing, mention/tag extraction, scheduling or pricing rules | The model, or a small pure class with unit tests |
| A block copied between two cubits (collaborator invites in boards and trips) | One repository method both call |
| Helpers two sibling cubits share (read-receipt batching, typing throttle) | A plain class in `common/`, owned as a field by each cubit |
| `dart:io`, file size checks, platform calls | A service or the model that owns the file |
| A long model file with many variants | `part` files per variant under a folder named after the model |

Leave in place, and say why in the report: state machines where every step
writes state (payment polling, multi-step wizards). Extracting them hides the
transitions and, in money flows, needs a device test to be safe.

---

## Repo-wide mechanical passes

Some findings are one rule broken in two hundred places (physical padding,
unlabelled icon buttons, pasted result mappers, raw casts). Fix them as a pass,
not feature by feature:

1. **Measure.** One search that lists every violation, saved as the baseline
   count (`rg -n "EdgeInsets.only\((left|right)" lib | wc -l`).
2. **Fix the mechanism first.** If the right thing can be made the default in a
   shared widget, helper or mixin (the press wrapper takes the label; the mixin
   maps the result), do that, so the pass is mostly deletion.
3. **Decide the exceptions up front** and write them down (LTR-only media
   timelines; a small × inside a chip keeps its small hit area).
4. **Sweep in batches by folder**, analyzer and tests after each, one commit
   per batch.
5. **Re-measure**: the search returns only the listed exceptions.
6. **Pin it**: a test or lint that fails on the next violation (see
   `flutter-testing`, convention-pinning tests). A pass without a pin decays.
7. **Record the rule** in `CLAUDE.md` in one or two lines.

Passes are good tasks for a junior teammate once steps 1–3 are done by someone
senior: the rule, the exemplar file, the exceptions and the "done" search are
written into the task.

---

## Removing dead code safely

Dead code is removed, not commented out. But "unused" claims are where
refactors go wrong, so verify each one:

1. **Search the bare identifier**, not `Class.member`. Formatters split long
   chains across lines (`AppStrings\n    .title`), and a search for
   `AppStrings.title` misses them. Search `lib/` **and** `test/`.
2. Account for indirect use: generated code (routes, adapters), string-based
   lookups (translation keys, asset paths, route names), reflection-like
   registries, `part` files, conditional imports, native side references.
3. **Let the analyzer confirm.** Delete the symbol and run `flutter analyze`:
   a real use becomes an error. For a file, delete it and analyze.
4. A symbol used only by its own test is dead: delete both.
5. Take the whole chain: the class, its registration, its route, its strings
   and translation keys, its assets, its tests and fakes, its mention in docs.
   Then search the old names once more.
6. Packages: remove from `pubspec.yaml` only after a search for its imports is
   empty in `lib/`, `test/` and native folders; note any lockfile / pod change
   it will cause.
7. Not dead: prepared data-layer methods for a screen the owner says is coming.
   List them as "unused by decision" instead of deleting.

---

## Near-duplicates: merge or leave?

Two screens or widgets that are 70–90% alike are not automatically a
duplication bug. Ask what makes them differ:

- **Same thing, drifted apart by accident** → merge into one shared widget;
  the differences become parameters or disappear.
- **Deliberately different designs** (two user roles' versions of a chat or an
  inbox; two DTOs following two backend schemas) → leave them separate. Merging
  changes one side's appearance or couples the app to a coincidence. Share only
  the non-visual helpers underneath.

Which case it is, is the owner's call. Report the pair with the similarity and
the visible differences, and merge only after a decision. Once decided "leave",
record it so the next audit does not raise it again.

---

## Workflow

1. **Map** the feature (list files; read view/cubit/state/models/enums/widgets/mixin).
2. **Audit** — produce a findings list: each finding = `file:line` + which smell + the fix.
   Quote the offending code briefly. Group by file.
3. **Plan** — present the findings + the planned changes, ordered (models/extensions →
   common widgets → cubit/mixin → view). Get the owner's approval before editing
   (the owner reviews plans before large refactors).
4. **Execute** in that order, in small batches. After each batch run `flutter analyze`
   and the feature's tests. Preserve behavior; keep the project's Cubit-method
   comments (one line each, in the project's language).
5. **Verify** — analyzer clean, tests green and unchanged. State what was verified
   statically and what still needs eyes on a device (paddings/gaps, a flow that
   needs a second account or a payment sandbox). If the owner runs the app
   themselves, give them the list instead of claiming it was checked.
6. **Generalize** — if a fix produced a reusable widget/extension/animation, place it in
   `common`/`core` so the NEXT feature reuses it. If a rule was violated in more
   than one place, pin it with a test. Record a new durable convention in the
   project's `CLAUDE.md` (and saved feedback, if the environment has it).
7. **Commit shape** — one concern per commit (a rename, a move, a behaviour-neutral
   extraction), so a reviewer can verify each mechanically and a bisect lands on
   something small. Never mix a refactor with a behaviour change.

---

## Self-check before declaring done

- [ ] View reads top-to-bottom; no private widget classes, no `build*` methods, no `*Screen`.
- [ ] No widget with a wall of params — data is modelled.
- [ ] No `ChangeNotifier`/`ValueNotifier` and no second cubit in the feature — draft/session fields on the feature's single Cubit instead.
- [ ] No `BuildContext`/snackbar/navigation in the Cubit; no request in its constructor; no `.data!`.
- [ ] Orchestration in the feature's single `*_view_mixin.dart`; enum mappings on enums; formatters in extensions.
- [ ] If a cubit/datasource/repository was removed or merged: its get_it registration and tests went with it, and a `grep` for the old name is empty.
- [ ] Common widgets reused, not duplicated; new shared bits promoted to `common`/`core`.
- [ ] No laundered magic numbers; tokens everywhere; real empty/error states.
- [ ] Every state/model field is in `props`; awaits before `emit` are guarded; superseded requests are dropped.
- [ ] Builders scoped (`buildWhen` / `select`); long lists lazy; one-sided layout directional; icon buttons labelled.
- [ ] No logic copied between cubits or repositories; shared helper used; oversized cubit slimmed by moving logic down, not by a second cubit.
- [ ] Every "unused" removal was confirmed by a bare-identifier search in `lib/` + `test/` and by the analyzer; the whole chain (registration, route, strings, assets, tests) went with it.
- [ ] Near-duplicates were merged only on the owner's decision; "leave" decisions recorded.
- [ ] Behavior unchanged; `flutter analyze` clean; tests pass unchanged; Cubit-method comments intact.
- [ ] No narrating comments added to views/widgets/models (the project's comment policy applies).
- [ ] Unverified items (device-only checks) listed for the owner.
