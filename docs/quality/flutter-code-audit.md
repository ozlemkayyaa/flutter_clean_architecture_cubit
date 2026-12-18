---
name: flutter-code-audit
description: >-
  Run a senior-level, whole-repository audit of a Flutter app and produce an
  actionable findings report: memory and lifecycle, state and async races,
  data layer and networking, UI performance / accessibility / RTL, dead code,
  duplication, dependencies, lints, tests, architecture boundaries and release
  configuration. Use when asked for "kod denetimi", "analiz raporu", "projeyi
  incele", "senior gözüyle bak", "release'e hazır mı", "code audit", "tech debt
  report", or before a release / handover. Produces a prioritised, file:line
  list with a fix per item, respects earlier owner decisions, and marks items a
  junior can take. Companion to flutter-refactor (fixes findings),
  flutter-lifecycle-safety, flutter-testing, flutter-api-integration.
---

# Flutter Code Audit — findings a team can act on

An audit is only as good as the next action it enables. The output is a list
of verified problems, each with a location, a consequence and a fix, ordered by
what hurts first. No essays, no restating the architecture, no praise padding.

---

## 0) Before scanning

1. Read `CLAUDE.md`, the architecture document, and the **previous audit with
   its decisions section**. Items the owner ruled "stays", "deliberate" or
   "waiting on X" are not reported again unless the reason no longer holds (say
   which reason expired). Earlier "closed" items are re-checked only for
   regressions.
2. Record the baseline at the top of the report: branch and commit, file and
   line counts, test file count, `flutter analyze` result.
3. Note who else is changing the code (other branches, an intern's task branch
   with `TODO: <NAME>` markers): findings already assigned there are linked,
   not duplicated.
4. Static audit only unless asked otherwise. Never probe live auth / OTP /
   payment endpoints; never print secrets, only paths.

---

## 1) Dimensions and what to look for

Split the scan by dimension; on a large repo run them in parallel (one
reviewer per dimension), each told what was already decided.

| Dimension | Look for | Skill with the rules |
|---|---|---|
| Lifecycle & memory | undisposed controllers / subscriptions, emit after close, stale responses, session bleed across accounts, media pools, temp files, unbounded caches | `flutter-lifecycle-safety` |
| State | fields missing from `props`, flag soup, optimistic updates without rollback, cubit→cubit calls, god cubits, convention drift (second cubit, `*Tick`, requests in constructors) | `flutter-clean-architecture` |
| Data & network | strict casts on wire data, absent amounts as 0, unknown enums masquerading, date-only via `toUtc`, retry/refresh replay of multipart, errors escaping results, raw backend messages in UI, legacy mocks | `flutter-api-integration` |
| UI | unscoped builders, heavy `build`, non-lazy lists, full-size decodes, offscreen layers in scrolls, physical left/right, unlabelled icon buttons, missing error states, hard-coded strings | `flutter-widget-architecture` |
| Dead & duplicate | never-imported files, unused symbols / tokens / assets / translation keys, copied helpers, near-duplicate screens | `flutter-refactor` |
| Project health | unused / outdated / misplaced packages, missing lints, `// ignore` count, `!` and `dynamic` hot spots, untested areas, duplicated fakes, import-boundary violations, release config, CI | `flutter-testing` |

---

## 2) Commands that pay off

Adjust paths to the project.

```bash
# size hot spots
find lib -name '*.dart' ! -name '*.g.dart' ! -name '*.gr.dart' | xargs wc -l | sort -rn | head -30

# never-imported files: each file's package path must appear in some import/export/part
for f in $(find lib -name '*.dart' ! -name '*.g.dart' ! -name '*.gr.dart' ! -path lib/main.dart); do
  p=${f#lib/}; rg -q --fixed-strings "$p" lib test || echo "$f"
done

# boundary violations
rg -l "data/datasources" lib/app/features/presentation
rg -l "package:<app>/app/" lib/core
rg -l "features/presentation" lib/app/common

# async safety candidates
rg -n "StreamSubscription|\.listen\(|Timer\(" lib
rg -n "registerLazySingleton|registerSingleton" lib/app/common/get_it

# wire-parsing hazards
rg -n "as int\b|as String\b(?!\?)|as Map<|DateTime\.parse\(" lib/app/features/data/models

# UI hazards
rg -n "BlocBuilder<|BlocConsumer<" lib/app/features/presentation/**/view | rg -v buildWhen
rg -n "context\.watch<" lib
rg -n "EdgeInsets\.only\((left|right)|Positioned\((left|right)|Alignment\.center(Left|Right)" lib
rg -n "class _\w+ extends (Stateless|Stateful)Widget" lib/app/features
rg -n "Widget _build" lib

# hygiene counts
rg -c "// ignore" lib | sort -t: -k2 -rn | head
rg -n "TODO|FIXME|HACK" lib | wc -l
flutter pub outdated
```

Techniques that worked on a 140k-line app:

- **Dead files by reachability**, not reference count: walk the
  `import|export|part` closure from `lib/main.dart` (resolve `package:<app>/` and
  relative URIs) and list what is not reached; list separately the files only
  `test/` reaches.
- **Lint probe without touching the repo**: copy `lib/`, `test/`, `pubspec.*`
  and `.dart_tool/package_config.json` into a scratch folder (copy, do not
  symlink: the analyzer resolves real paths and picks up the original options
  file), write a richer `analysis_options.yaml` there, run `dart analyze`, and
  count per rule. The table "lint → violations" decides which lints are free to
  enable today.
- **Import graph by layer**: classify each import edge (presentation →
  datasources, data → presentation, core → app, common → features) and count
  feature → feature pairs; a pair present in both directions is a cycle, and the
  most-imported targets are promotion candidates.
- **Field-vs-`props` script**: for every Equatable class, compare `final`
  fields to `props` entries. Zero drift today makes it a cheap pinning test.
- **Store version gate**: a shipped app needs a way to retire a build. Missing
  gate, or one that cannot fire (Remote Config defaults with no
  `fetchAndActivate`, `int.parse` on console values swallowed by a `catch`,
  a dialog instead of a root overlay, no store link) is a P2 finding; see
  flutter-app-update-gate.
- **Test-gap map**: for each cubit and repository implementation, search its
  class name in `test/`; weight the untested ones by branch count.
- **Release configuration**: a crash-symbol upload path exists for every
  platform (search the build phases by name and read the script: with Swift
  Package Manager the Crashlytics `run` script lives under `SourcePackages/`,
  not `${PODS_ROOT}`, so a CocoaPods-path grep reports a false "missing"); every secret placeholder (`${KEY}`, `$(KEY)`) has a committed
  template and fails the release build when empty; every iOS
  `NS*UsageDescription` says what the app really does with it (do not
  recommend deleting a key just because the app never requests that level:
  a plugin that references the API in the binary still triggers Apple's
  missing-purpose-string rejection); `flutter pub outdated` checked for
  "(discontinued)".
- **Docs drift**: spot-check five concrete claims of `CLAUDE.md` /
  architecture docs (mock count, crash reporting, codegen, folder tree, which
  layers have tests). Agents treat those files as truth; stale lines there
  produce wrong code later.

**Parallel reviewers disagree.** When two dimensions report contradicting
facts (one says a field was removed, another that it is still there), check the
code yourself before writing either into the report.

**Unused-symbol claims are the most error-prone part of an audit.** Search the
bare identifier (formatters split `AppStrings\n    .title` across lines), search
`lib/` and `test/`, account for generated code and string-based lookups
(translation keys, asset paths, route names), and confirm the top candidates by
deleting locally and running the analyzer before listing them. A symbol used
only by its own test is dead; say so.

---

## 3) Verification bar

- Every item is read in the file, not inferred from a grep hit.
- Mark each item **verified** (code path read, trigger clear) or **probable**
  (depends on device, backend behaviour or timing). Do not upgrade probable to
  verified because it sounds right.
- Give the location as `path:line`. Use short path prefixes defined once at the
  top (`P/` = presentation, `D/` = data, `C/` = common).
- One finding = one defect. Twenty instances of the same rule are one finding
  with a count, the worst three locations, and the search that lists the rest.

---

## 4) Severity

| Level | Meaning |
|---|---|
| **P1** | Will hurt users or the release in normal use: crash, data loss, money shown wrong, one account's data visible to another, native resource exhaustion, security exposure, store rejection |
| **P2** | Real bug on an edge path, or a maintainability hazard that will cause the next bug (god object, logic copied in several places, missing test on a money path) |
| **P3** | Hygiene: convention drift, dead code, naming, small duplication |

Tag mechanical, low-risk items a junior can do with **[Z]** (or the team's
marker), and write them so they can be handed over: rule, location list,
exemplar, "done when" search.

---

## 5) Report format

Write it to the project's docs folder (`docs/CODE_AUDIT_<date>.md`), in the
owner's language, terse:

```markdown
# <App> — Code Audit (<date>)

`<branch>` @ `<sha>` · lib/ N files / N lines · analyze: clean · N test files.
Static review. Markers: (m) = probable · [Z] = junior-ready.
Paths: P/ = …, D/ = …, C/ = …

## Summary
- 3–6 lines: what is most at risk, what is healthy, recommended order.

## A. Release blockers (P1)
- **A1. <claim in one line>** `path:line` — <consequence>. **Fix:** <one sentence>.

## B. Memory & lifecycle
## C. State & async
## D. Data & network
## E. UI, performance, accessibility, RTL
## F. Dead code & leftovers
## G. Duplication
## H. Project health (deps, lints, tests, CI, release config)

## Clean — no need to look again
- Short bullets of what was checked and is fine.

## Decisions honoured
- Items deliberately not reported, with the decision they follow.

## Suggested order
1. … (by risk, then by cost)
```

Within each section: most severe first, numbered so items can be referenced in
commits and conversations (`D7`). No paragraphs of explanation; if a fix needs
more than one sentence, it is its own task.

---

## 6) After the report

- Ask the owner to rule on items that are decisions, not defects (merge two
  screens? delete an unreachable flow? change a default?). Record the rulings in
  a **Decisions** section at the top of the report so the next audit honours
  them.
- Fix in the suggested order with `flutter-refactor`; update each item's
  status in the report (`closed`, `left by decision`, `waiting on backend`).
- Turn every rule broken more than once into a pinning test or lint.
- Fold durable lessons back into the skills and `CLAUDE.md`, so the next
  project starts where this one ended.

## Self-check

- [ ] Previous decisions read and honoured; regressions checked.
- [ ] Every finding read in code; verified vs probable marked; file:line given.
- [ ] Repeated violations grouped with a count and a search.
- [ ] Unused-symbol claims confirmed by bare-identifier search in lib + test.
- [ ] Severity by user impact; junior-ready items tagged.
- [ ] Report terse, numbered, in the project docs folder, with a "clean" list and a suggested order.
