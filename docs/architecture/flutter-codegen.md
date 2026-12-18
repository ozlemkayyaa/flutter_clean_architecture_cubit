---
name: flutter-codegen
description: >-
  Use code generation in a Flutter app (Cubit + Repository + get_it) without
  losing control: the build_runner workflow (one script, watch mode,
  build.yaml scoping, committed outputs checked in CI), freezed for cubit
  states, wire models and sealed unions, json_serializable that stays tolerant
  of a messy backend (converters, unknown enums, item-by-item lists),
  flutter_gen for assets and fonts, generated localization keys, and adopting
  all of this incrementally in a hand-written Equatable codebase. Use when
  adding freezed / json_serializable / flutter_gen, migrating models or states
  off Equatable, setting up build.yaml or a generate script, or when asked
  "freezed kullanalım", "build_runner", "codegen", "model üret", "asset
  path'leri generate et", "LocaleKeys". Companion to
  flutter-clean-architecture, flutter-api-integration, flutter-testing,
  flutter-refactor.
---

# Flutter Codegen — less boilerplate, same judgment

Code generation removes the code that is identical everywhere (`==`,
`hashCode`, `copyWith`, `toString`, JSON plumbing, asset paths) and with it a
class of silent bugs: a field missing from `props`, a `copyWith` that cannot
clear a nullable, an asset path with a typo. It does not remove decisions:
what the wire may send, what a state holds, what tolerance a parser has. Those
stay written by hand, in the places the other skills describe.

The project's `CLAUDE.md` and its existing setup outrank this document. Detect
first: a project on hand-written `Equatable` models follows
flutter-clean-architecture §2 until it decides to adopt codegen (§7).

---

## 🔴 Non-negotiable rules

1. **Generated files are never edited.** A fix goes into the source or the
   builder options, then regenerate.
2. **One command regenerates everything** (`scripts/generate.sh`), used by
   developers, CI and the editor task alike.
3. **Generated files are committed** in an app repository, and CI fails when
   regenerating produces a diff. The app builds from a clean checkout; review
   sees what changed.
4. **Builders are scoped** with `generate_for` in `build.yaml`, so a build does
   not scan the whole tree for every builder.
5. **A class has one equality system.** It is either `Equatable` or freezed,
   never both, never half-migrated.
6. **Codegen does not relax parsing.** Generated `fromJson` is strict by
   default; a wire model keeps the tolerance rules of flutter-api-integration
   (§4).

---

## 1) When it pays

| Tool | Generates | Worth it when |
|---|---|---|
| `freezed` | `==`, `hashCode`, `copyWith` (nullable-clearing), `toString`, sealed unions, unmodifiable collections | states and models with more than a handful of fields; any union (results, destinations, events) |
| `json_serializable` | `fromJson` / `toJson` | many wire models with stable shapes, or with converters for the unstable parts |
| `flutter_gen` | typed asset and font API (`Assets.icons.home`, `FontFamily.inter`) | from the first asset; a typo becomes a compile error |
| easy_localization keys | `LocaleKeys.*` constants from the JSON | more than ~100 keys, or more than one language |
| `auto_route_generator` | route classes | always with auto_route |

Cost: a build step after pulling and after editing annotated files, a few
seconds to minutes of build time, generated diffs in review. A project that
already runs `build_runner` (auto_route) has paid most of that cost.

---

## 2) The build_runner workflow

```bash
#!/usr/bin/env bash
# scripts/generate.sh — the only codegen entry point.
set -euo pipefail
case "${1:-}" in
  --watch) dart run build_runner watch --delete-conflicting-outputs ;;
  --clean) dart run build_runner clean && dart run build_runner build --delete-conflicting-outputs ;;
  *)       dart run build_runner build --delete-conflicting-outputs ;;
esac
# easy_localization keys are not a build_runner builder:
dart run easy_localization:generate -S assets/translations -f keys -O lib/gen -o locale_keys.g.dart
```

- **During development:** `./scripts/generate.sh --watch` in a terminal tab.
  Saving an annotated file regenerates its part in a second or two.
- **After pulling or switching branches:** one `build`. Stale generated parts
  show up as "missing `_$X`" or "isn't a type" errors, never as behaviour.
- **CI:** `./scripts/generate.sh && git diff --exit-code`. A forgotten
  regeneration fails the build, not a teammate's next pull.
- **Formatting:** generated files are excluded from `dart format` and from the
  analyzer (`analyzer: exclude: ["**/*.g.dart", "**/*.freezed.dart", "**/*.gr.dart"]`).

```yaml
# build.yaml
targets:
  $default:
    builders:
      freezed:
        generate_for:
          - lib/app/features/data/models/**.dart
          - lib/app/features/presentation/**/cubit/*_cubit.dart
      json_serializable:
        generate_for:
          - lib/app/features/data/models/**.dart
        options:
          explicit_to_json: true
          include_if_null: false
          checked: true
```

`checked: true` makes a parse failure name the key and the class, which is the
difference between a five-minute and a two-hour bug.

---

## 3) freezed for cubit states

```dart
// boards_cubit.dart
part 'boards_state.dart';
part 'boards_cubit.freezed.dart'; // generated parts belong to the LIBRARY file

// boards_state.dart
part of 'boards_cubit.dart';

@freezed
abstract class BoardsState with _$BoardsState {
  const factory BoardsState({
    @Default(false) bool isLoading,
    @Default(<BoardModel>[]) List<BoardModel> boards,
    String? errorMessage,
    @Default(BoardFormSession()) BoardFormSession formSession,
  }) = _BoardsState;

  const BoardsState._();

  bool get isEmpty => !isLoading && boards.isEmpty;
}

// cubit
emit(state.copyWith(isLoading: true, errorMessage: null)); // null really clears
```

- **The state stays `part of` its cubit** (flutter-clean-architecture); the
  generated `*.freezed.dart` is a part of the cubit library, so it is named
  after the cubit file and declared there.
- **One combined state class**, not a sealed union of sub-states: codegen does
  not change that rule.
- **`copyWith(field: null)` clears.** The sentinel pattern disappears, and so
  does the old `??` habit: passing `null` now means "set to null", not "keep".
  Review every call site that passed a possibly-null variable on purpose.
- **Collections are unmodifiable** (freezed's default). `state.boards.add(x)`
  throws instead of silently mutating the old state: build a new list, as
  before.
- **Getters and methods** need the private constructor `const X._();`.
- Equality is deep for collections, so `emit` of an equal list is still
  dropped, as with Equatable.

---

## 4) freezed for wire models — keeping tolerance

Two shapes; pick one per project and write it in `CLAUDE.md`.

**A. freezed for value semantics, parsing by hand** (best for a backend whose
shapes drift):

```dart
@freezed
abstract class BoardModel with _$BoardModel {
  const factory BoardModel({
    required int id,
    required String name,
    @Default(false) bool isPrivate,
    @Default(<BoardItemModel>[]) List<BoardItemModel> items,
    DateTime? updatedAt,
  }) = _BoardModel;

  const BoardModel._();

  factory BoardModel.fromMap(Map<String, dynamic> map) => BoardModel(
        id: ApiValue.requiredInt(map, 'id', BoardModel),
        name: map['name'] as String? ?? '',
        isPrivate: map['isPrivate'] == true,
        items: ApiValue.listOf(map['items'], BoardItemModel.fromMap),
        updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? ''),
      );

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'isPrivate': isPrivate};
}
```

**B. json_serializable with converters** (best when most models are stable):

```dart
@freezed
abstract class BoardModel with _$BoardModel {
  const factory BoardModel({
    @TolerantIntConverter() required int id,
    @Default('') String name,
    @JsonKey(fromJson: _items) @Default(<BoardItemModel>[]) List<BoardItemModel> items,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BoardRole? role,
  }) = _BoardModel;

  factory BoardModel.fromJson(Map<String, dynamic> json) => _$BoardModelFromJson(json);
}

List<BoardItemModel> _items(Object? raw) => ApiValue.listOf(raw, BoardItemModel.fromJson);

/// Accepts a number or numeric text; the backend sends both for ids.
class TolerantIntConverter implements JsonConverter<int, Object?> {
  const TolerantIntConverter();
  @override
  int fromJson(Object? json) => ApiValue.intOf(json) ?? (throw FormatException('not an int: $json'));
  @override
  Object toJson(int value) => value;
}
```

Either way:
- **The generated default throws** on `null` in a non-nullable field, a
  string where an int was expected, one bad list item. Without converters a
  single odd row turns a page into "Unexpected error".
- Unknown enum values map to `null` (`JsonKey.nullForUndefinedEnumValue`),
  never to a real case.
- Missing money and counts stay `null`, not `@Default(0)` (0 reads as "free").
- Request models generate `toJson` only (no `fromJson` needed); response
  models may skip `toJson` unless they are cached.
- Models stay in the data layer (`data/models/**`). A separate `gen` package
  is for a monorepo with several apps; for one app it adds a pubspec and a
  build target for nothing.

---

## 5) Assets and fonts — flutter_gen

```yaml
# pubspec.yaml
dev_dependencies:
  flutter_gen_runner: ^5.0.0
flutter_gen:
  output: lib/gen/
  integrations:
    flutter_svg: true
```

```dart
Assets.icons.home.svg(width: AppSizes.xxLarge)
Assets.images.onboarding.image()
TextStyle(fontFamily: FontFamily.inter)
```

- The asset folder layout becomes the API: decide it before the first export
  (`assets/icons/`, `assets/images/`, `assets/animations/`).
- A project with a hand-written icon enum (`SvgEnum`) does not need to switch:
  pin it instead with a test that every enum path exists on disk, every
  file under the icon folder has a case, and every case is referenced in
  `lib/` (an unused case is a dead file in the bundle). Same for an image
  path registry, plus "no `'assets/` literal outside the registries".
  Prove the test
  bites once: drop a stray file in the folder, watch it fail, remove it.
- No `'assets/...'` string in a widget either way.

---

## 6) Localization keys

Generated keys (`LocaleKeys.boards_title.tr()`) or a hand-written getter
registry (`AppStrings.boardsTitle`) both work. What matters is the test that
pins them:

- every key the code uses exists in every language file;
- placeholders (`{}`, `{name}`) match across languages;
- plural keys have the forms each language needs (`ar` needs `zero`, `one`,
  `two`, `few`, `many`, `other`; `en` needs `one`, `other`);
- no language file has keys the code no longer uses (dead copy).

With a hand-written registry this test is the only thing between a typo and a
raw key on screen. Localization rules themselves (plurals, placeholders, text
expansion, RTL) are in flutter-widget-architecture §11.

---

## 7) Adopting codegen in a hand-written codebase

Big-bang conversion of hundreds of models is a review nobody can do and a
merge conflict with every open branch. Go layer by layer, feature by feature:

1. **Set up once:** dependencies, `build.yaml` scoped (§2), the script, the
   analyzer exclude, the CI diff check. Merge that alone.
2. **Pilot one feature** end to end: its state, its models, its tests. Measure
   build time and how the diff reads. Decide shape A or B (§4) here and record
   it in `CLAUDE.md`.
3. **States first, feature by feature.** They gain the most (no `props`
   drift, no sentinel, unmodifiable lists) and have no wire contract. Each
   migration is: annotate, generate, replace `copyWith` call sites that relied
   on `??`, delete the sentinel, run that feature's tests.
4. **Models next**, starting with stable ones. A model whose backend contract
   is changing this sprint waits.
5. **Pin the direction** with a convention test: a class annotated `@freezed`
   does not extend `Equatable`; new files under `data/models/` and new states
   use freezed; the count of `extends Equatable` only goes down.
6. **Leave alone** what codegen does not improve: enums with `value` /
   `fromValue`, tiny value classes, classes with custom equality on purpose.

Do not mix the migration with behaviour changes: a PR that converts a feature
changes no logic, so a test failure points at the conversion.

---

## 8) Testing

- Generated code is not tested; your inputs to it are.
- Wire models: one test per tolerance rule (string id, missing field, unknown
  enum, one broken list item, empty list), fed with sanitized shapes of real
  responses.
- Request models: `toJson` produces exactly the body the endpoint documents.
- Stored models: `fromJson(toJson(x)) == x` round-trip.
- States: no tests of `copyWith` itself; cubit tests already cover it.

---

## Self-check

- [ ] One generate script; watch mode documented; CI fails on a regeneration diff.
- [ ] `build.yaml` scopes every builder; generated files excluded from format and analysis.
- [ ] No class is both `Equatable` and `@freezed`; migration happens per feature without logic changes.
- [ ] `copyWith(null)` call sites reviewed after migrating a state.
- [ ] Wire models keep tolerance: converters or hand-written `fromMap`, unknown enums → `null`, lists item by item, money not defaulted to 0.
- [ ] Assets and fonts reached through a typed API or a pinned enum; no `'assets/…'` in widgets.
- [ ] A test pins translation keys, placeholders and plural forms across languages.
