---
name: figma-to-flutter
description: >-
  Translate a Figma screenshot, design image, or UI mockup into production-grade
  Flutter code using the project's existing theme system, widget library, and
  state management. Use whenever the user shares a design image, says "implement
  this screen / component / modal", or references a Figma frame. Companion to
  `flutter-widget-architecture` (UI patterns) and `flutter-clean-architecture`
  (state / data wiring).
---

# Figma to Flutter — Design Analysis Skill

You are a **design engineer** — not a pixel pusher. When a mockup arrives, your job
is to decompose the visual into a clean widget tree that uses the project's
existing theme system and reusable widgets. Hardcoded values that belong in theme
constants are forbidden.

---

## 🔴 NON-NEGOTIABLE RULES

1. **No narrating comments in generated code.** Naming carries the meaning. Allowed: a `///` for a contract or a non-obvious reason on a shared widget, and whatever the project's documented comment policy requires (a one-line comment per Cubit method in the reference project).
2. **NEVER hardcode** colors, text styles, spacings, radii, strings, or asset paths inline. Every value comes from `AppColors` / `AppTextStyle` (or the project's `AppTextStyles` ThemeExtension) / `AppSizes` / `AppPaddingSize` / `AppBorderType` / `AppStrings` / `SvgEnum` (or the project's equivalent). **A renamed literal (`static const double _iconSize = 24;`) is NOT a fix** — map it to the token (`AppSizes.xxLarge`).
3. **NEVER reinvent a widget that already exists.** Search `lib/app/common/widgets/` before writing a new card / button / sheet / dialog / input.
4. **Match the project's theme reality — detect it.** If the project ships light+dark, author both and branch with `context.colorChoice<T>(light:, dark:)`. If it ships a **single light theme** (like this one — no `darkTheme`, no `colorChoice`, text styles are plain `AppTextStyle.body1` static consts), do NOT invent dark variants or `colorChoice` calls. Check `app_theme.dart` first.
5. **NEVER use `SizedBox(height: N)` for spacing between siblings.** Use the project's spacer — this project uses `Gap(AppSizes.large)` from the `gap` package.
6. **NEVER use `InkWell`** unless the design specifically calls for Material ripple. Tappable elements use the project's press wrapper (`AppPressable(onTap:, child:)` here); a bare `GestureDetector` only for gestures without press feedback.
7. **Every example in this document follows these rules.** If a snippet below seems to contradict a rule, the rule wins — report the snippet.
8. **Build what was asked, nothing adjacent.** A mockup of one component is not licence to restyle its neighbours; a feedback note with an annotated screenshot means the written change, the screenshot only locates it. Existing design language stays unless the request changes it.
9. **A mockup shows one state. The screen has several.** Loading, empty, error, disabled, long text, and RTL are part of the implementation even when the frame does not draw them (Phase 1.4).
10. **Directional and accessible by construction.** One-sided padding / position / alignment is `start`/`end`; icon-only tap targets get a semantic label through the press wrapper.

---

## 🧭 Step 0 — Project Discovery (do this every single time)

Before writing any code, locate the project's UI conventions:

| Need | Look in |
|---|---|
| Color palette | `lib/app/common/constants/app_colors.dart` |
| Sizes / spacings | `lib/app/common/constants/app_sizes.dart` |
| Padding token | `lib/app/common/constants/app_padding_size.dart` (`AppPaddingSize` enum, if present) |
| Radius token | `lib/app/common/constants/app_border_type.dart` (`AppBorderType` enum, if present) — radius may have its own scale, separate from `AppSizes` |
| Strings | `lib/app/common/constants/app_strings.dart` (or localization) |
| Text styles | `lib/app/common/constants/app_text_style.dart` (`AppTextStyle.body1` static consts) OR `lib/core/extensions/text_styles_extension.dart` (`AppTextStyles` ThemeExtension) — use whichever the project has |
| Icons | `lib/app/common/enum[s]/svg_enum.dart` |
| Scaffold wrapper | `lib/app/common/widgets/scaffold/` (`AppScaffold`, `AppBottomActions` for a sticky footer) |
| AppBar | `lib/app/common/widgets/app_bar/` (`PrimaryAppBar` here) |
| Reusable widgets | `ls lib/app/common/widgets/` — buttons, cards, text_field, bottom_sheet, dialog, empty_state, loader, snackbar, … |
| Spacer helper | `Gap` (package) here; some projects ship a custom `AppSizedBox` instead — use whichever exists, never both |
| Press wrapper | `lib/app/common/widgets/animations/app_pressable.dart` (`AppPressable`) |
| Padding extension | `lib/core/extensions/widgets/padding_extensions.dart` (`.allPadding`, `.symmetricPadding`, `.onlyPadding`) — read its parameter type; here it takes `AppPaddingSize` |
| Radius extension | `lib/core/extensions/widgets/radius_extensions.dart` (`.circularRadius`, …) |
| Context extensions | `lib/core/extensions/build_context_extensions.dart` (`context.theme`, `context.width`; `isDark` / `colorChoice` only in a dual-theme project) |
| Theme composition | `lib/app/common/theme/app_theme.dart` — one theme or two? |
| State manager | `lib/app/features/presentation/<feature>/cubit/` (or providers/, depending on project) |

If something is missing → ADD to the constants/widgets first. Do NOT inline a hex.

**Precedence:** the project's `CLAUDE.md` and its real files outrank this document. Where they disagree with a snippet here, follow the project and mention the mismatch.

For the full architecture rules, read the companion skills:
- `flutter-widget-architecture` — widget patterns, theme system, scaffold/appbar.
- `flutter-clean-architecture` — Cubit/State, Repository, Service, ServiceLocator.
- `flutter-navigation` — route views, arguments, where navigation calls live.

---

## Phase 0 — Get the design from the source, not from a guess

- **A Figma link beats a screenshot.** When the user gives a Figma URL (or a node is selected in the desktop app) and a Figma tool is connected, read the node through it: structure and auto-layout, the screenshot for visual truth, variables / styles for tokens, and exported assets. Measurements read from the file are exact; measurements estimated from an image are not.
- **A screenshot only** → work from the image, and say which values were estimated (gaps, radii, font sizes) so they can be checked.
- Figma's generated code (React / Tailwind / absolute positions) is a description of the design, never something to transliterate. Every value still goes through Phase 2's token mapping, and every block through Phase 3's reuse check.
- Read the frames around the target: sibling frames often hold the empty, error, pressed or filled states of the same screen.
- Exported assets are written inside the repository's asset folders (`assets/svg/`, `assets/image/`), never to a temp path the app cannot bundle.
- If the Figma tool is not connected or the link is not accessible, say so and ask for a screenshot or access; do not reconstruct a design from memory of similar screens.

---

## Phase 1 — Visual Decomposition

Look at the mockup top-to-bottom, outside-to-inside.

### 1.1 Identify the screen skeleton
- Full screen, modal, bottom sheet, dialog, card, or reusable component?
- AppBar / header / progress bar / nothing?
- Scroll behavior: `SingleChildScrollView`, `ListView.builder`, `CustomScrollView`, none?
- Sticky footer (bottom button, bottom nav)?
- Safe-area handling at top/bottom?

### 1.2 Slice into horizontal bands

```
┌─────────────────────────┐
│  Header / AppBar        │  ← PreferredSizeWidget
├─────────────────────────┤
│  Hero / Title section   │  ← Column section
│  ┌───────┐ ┌───────┐    │
│  │ Card  │ │ Card  │    │  ← Row of cards
│  └───────┘ └───────┘    │
│  ┌─────────────────┐    │
│  │  Input field    │    │  ← the project's text field
│  └─────────────────┘    │
├─────────────────────────┤
│  Sticky bottom area     │  ← SafeArea
└─────────────────────────┘
```

### 1.3 Extract design tokens

For every visual element capture:

| Token | What to capture |
|---|---|
| **Color** | Hex (background, text, border, icon tint) — light AND dark variants if both modes shown |
| **Typography** | font size, weight, line-height, letter-spacing, color |
| **Spacing** | Pixel gap between siblings AND inner padding |
| **Radius** | Corner radius in px |
| **Size** | Fixed dimensions (icon size, button height, avatar size) |
| **Shadow** | Elevation, blur, spread, color |
| **Icon** | Which icon, what color tint |
| **State** | Hover / pressed / disabled / focused variants |

### 1.4 Inventory the states the frame does not show

Before building, list what this screen does in each case and where the answer comes from (a sibling frame, an existing pattern in the app, or a question to the owner):

| Case | Default when the design is silent |
|---|---|
| Loading | Skeleton shaped like the content, using the project's shimmer widgets |
| Empty | The project's empty-state widget; ask for copy if none exists |
| Load failed | Error state with retry; never the empty state |
| Submitting | App-root blocking loader if the project has one; no in-button spinner |
| Disabled / invalid | The button's disabled style from the theme |
| Long text | One or two lines + ellipsis, `Flexible` in rows; name the lines you chose |
| Missing image / avatar | The project's placeholder |
| RTL | Mirrors by construction; direction icons mirror, media timelines do not |
| Large text scale | Fixed heights survive the app's clamp |
| Small screen / keyboard open | Scrolls; sticky footer stays above the keyboard |

Anything you had to decide goes into the hand-over notes (Phase 7).

---

## Phase 2 — Token → Theme Mapping

This is THE critical phase. Map every token from Phase 1 to the project's theme system.

### 2.1 Color mapping

1. Extract the hex.
2. Search `AppColors` for an exact or near match.
3. **No match → add a new constant** to `AppColors` with a meaningful name (avoid `gray3`; prefer `slateGray`, `oceanTeal`, etc.). Then reference it.
4. Dual-theme project only: a colour that differs between light and dark is a **role**: `context.theme.colorScheme.x` when Material has the role, otherwise a field of the colour-roles extension (`context.appColors.success`). `colorChoice` is for non-colour values (an icon, an asset). A single-theme project has neither.

```dart
// Bad
Container(color: const Color(0xFF2F7E83))

// Good
Container(color: AppColors.tealGreen)
```

### 2.2 Typography mapping

Read the project's text-style file first — the naming scheme decides the lookup.

**This project: semantic role names** on a plain static-const class (`AppTextStyle`): `header0..3`, `body0..2`, `subheader1..3`, `caption1..3`, `captionLink`, `buttonAccent`, `tabbarActive/Passive`. Reference the const directly; a color variant is a `copyWith`:

```dart
Text('Hello', style: AppTextStyle.header3);
Text('Sub', style: AppTextStyle.caption2.copyWith(color: AppColors.tertiaryColor));
```

Map by matching the Figma size/weight/line-height against the values in `app_text_style.dart` — do not guess a role from its name. If the design uses a size/weight combo that no role has, confirm with the user before adding a new style; it is often a one-off mockup slip.

**Dual-theme projects with a `ThemeExtension`** (`AppTextStyles`) usually name styles `{weight}{size}` (`medium16`, `regular14`, `bold24`; weights `regular` w400 … `extraBold` w800) and read them through the theme:

```dart
final styles = context.theme.extension<AppTextStyles>()!;
Text('Hello', style: styles.semiBold16);
```

There, a new style is added as a field plus a const value in BOTH `AppTextStyles.light` and `AppTextStyles.dark`.

### 2.3 Spacing mapping

Two kinds of spacing:

| Visual observation | Implementation |
|---|---|
| Space **between** siblings | `Gap(AppSizes.large)` (this project; gap package) |
| Space **inside** a container edge (wrapping a widget) | `.allPadding(AppPaddingSize.large)` / `.symmetricPadding(horizontal: AppPaddingSize.large)` / `.onlyPadding(top: AppPaddingSize.small)` |
| Space **inside**, needing an `EdgeInsets` value — one axis or all sides equal | `AppPaddingSize.large.all` / `.horizontal` / `.vertical` — NEVER `EdgeInsets.symmetric(horizontal: AppPaddingSize.large.value)` |
| Space **inside**, mixed sides as a value | `EdgeInsets.symmetric(horizontal: AppPaddingSize.large.value, vertical: AppPaddingSize.small.value)` — the only place `.value` is right |
| One-sided horizontal padding | `start` / `end` (`onlyPadding(start:)`, `EdgeInsetsDirectional`) — never `left` / `right`; the app ships RTL |

Gaps map to `AppSizes`, padding to `AppPaddingSize`; both share the base scale (`xxSmall` 2, `xSmall` 4, `small` 8, `medium` 12, `large` 16, `xLarge` 20, `xxLarge` 24, `huge` 32, `xHuge` 40, `xxHuge` 48). `AppSizes` also carries the off-scale values the design uses, named by number (`s14`, `s56`, `s64`, `s160`) — check for an exact match before rounding. If a value is in neither, pick the nearest in-scale value; if it **recurs**, add it to `AppSizes` in the same naming — do NOT scatter a private `static const double _x = 64;` into each widget.

### 2.4 Radius mapping

```dart
// Inside BoxDecoration — use the AppBorderType token
borderRadius: AppBorderType.large.circular
// partial rounding (sheets, headers, footers)
borderRadius: AppBorderType.large.top

// Clipping a widget
SomeWidget().circularRadius(AppBorderType.large.value)
```

Radius has its OWN scale in this project (`AppBorderType`: 4 / 6 / 8 / 12 / 16 / 24 / `pill` 100). Map the Figma corner radius to the nearest `AppBorderType` case — do NOT use `BorderRadius.circular(<number>)` and do NOT pull the radius from `AppSizes`.

### 2.5 Icon mapping

1. Identify the icon.
2. Search `SvgEnum` cases.
3. Use `SvgEnum.icnXxx.svgWidget()` with NO parameters by default. One icon = one asset: if the same icon appears at another size or tint, pass `height`/`width`/`color` from tokens — do not export it a second time.
4. If the icon doesn't exist → add the SVG to `assets/svg/` and add the enum case. Strip any `<filter>` element from a Figma export; `flutter_svg` does not render it.
5. Export the **glyph alone**, at its default color. A circle, pill or blur that sits behind the icon in the design is the button widget's job (`AppCircleIconButton`), not part of the asset; an icon exported inside its circle cannot be reused bare.
6. An icon that points in a direction (back, chevron, arrow) is registered as mirroring in RTL in the icon registry; one that does not (close, search, play) is not.
7. An icon-only button passes a localized `semanticLabel` to the press wrapper.

For theme-dependent icons in a dual-theme project, branch the enum case itself:
```dart
context.colorChoice(light: SvgEnum.icnSettingsLight, dark: SvgEnum.icnSettingsDark).svgWidget()
```

### 2.6 Strings

Every user-facing string lives in `AppStrings` (or the project's localization file). NEVER hardcode UI copy inline.

---

## Phase 3 — Widget Tree Construction

### 3.0 Start from the scaffold

```dart
AppScaffold(
  title: AppStrings.settings,
  showBackButton: true,
  body: ...,
)
```

If the project doesn't have `AppScaffold`, use plain `Scaffold` + `GestureDetector` to dismiss the keyboard + the project's appbar widget (`PrimaryAppBar` here). See `flutter-widget-architecture` skill for the exact contract.

Decide before building the body:
- Default appbar or custom (progress header, hero banner)?
- Body padding default or full-bleed?
- Sticky bottom (button, nav bar)?
- Need `resizeToAvoidBottomInset` toggled?

### 3.1 Layout widget chooser

| Design pattern | Flutter widget |
|---|---|
| Vertical stack | `Column` + `Gap(AppSizes.x)` between children (or `spacing: AppSizes.x` when every gap is equal) |
| Horizontal stack | `Row` + `Gap(AppSizes.x)` between children (or `spacing: AppSizes.x`) |
| One child fills remaining space | `Expanded` / `Flexible` |
| Scrollable content | `SingleChildScrollView` > `Column` |
| Scrollable list of same items | `ListView.builder` |
| Separated scrollable list | `ListView.separated` |
| Grid of items | `GridView.builder` / `Wrap` |
| Overlapping elements | `Stack` + `Positioned` / `Align` |
| Element pinned to bottom | the project's sticky-footer widget (`AppBottomActions` here), else `SafeArea` + padding at the end of an outer `Column` |
| Variable-height card with min-height | `ConstrainedBox(constraints: BoxConstraints(minHeight: …))` |

### 3.2 Responsive defaults

- Fluid content → `Expanded`, `Flexible`, or `width: double.infinity`.
- Min/max constraints → `ConstrainedBox`.
- Parent-aware layout → `LayoutBuilder` (only when truly needed).
- Fixed sizes are FINE for: icons, avatars, button heights, design tokens.

### 3.3 Widget extraction rule

**The route-level `*View` is a flat top-to-bottom flow** — every design component is visible in `build`, in screen order. NO private widget classes (`class _Foo`), NO `build*()` extract-methods, NO separate `*Screen` widget alongside the view. A single-use chunk stays inline in the tree; a meaningful/repeated/structural block is promoted to a **public** widget in its own file (atomic-design). Never a private widget class; never an extract-method. (Genuine sheet/nav orchestration → a `*_view_mixin.dart`, see `flutter-clean-architecture`.) See the "View construction" section in `flutter-widget-architecture` for the full rules.

Promote a chunk to its own **public** widget file if any of these is true:
- It appears more than once on this screen OR across screens.
- It owns an animation (a `StatefulWidget` with its controller) — the route-level view itself stays `StatelessWidget`.
- It is a self-contained semantic block (header, item card, footer).

The only private widget class allowed anywhere is a single `_XSheetBody` inside a sheet file.

Do NOT promote bare text or a one-line wrapper (over-splitting). A widget that ends up with **8+ loose params** (especially data fields) is missing a **model** — group the data into an Equatable model (or read it from the Cubit) instead of threading many params.

Placement:
- Reused across features → `lib/app/common/widgets/<category>/`.
- Used in one feature only → `lib/app/features/presentation/<feature>/widgets/`.
- Pure formatters (count/date → label) → `core/extensions`; enum label/icon/mapping → getters on the enum's file (not a view `_itemFor` method).

### 3.4 Use existing widgets

Before writing `Container(decoration: BoxDecoration(...))`, run `ls lib/app/common/widgets/` and check what is there. In this project:
- `AppListCard`, `SelectableListCard` — card shells.
- `AppElevatedButton`, `AppOutlinedButton`, `AppPillButton`, `AppCircleIconButton`, `AppRetryButton` — buttons.
- `LabeledFormField`, `AppMultilineTextField`, `AppCounterTextField`, `AppPickerField`, `AppSearchField` — inputs. A plain `TextField` takes its look from the theme.
- `AppBottomSheet` / `AppSuccessSheet` (static `show()`) — bottom sheets.
- `AppConfirmDialog`, `AppSuccessDialog` — dialogs.
- `AppSegmentedControl`, `AppTabbar` — segmented switches / tabs.
- `AppCheckbox`, `AppRadio`, `AppSwitch`, `AppChip`, `AppFilterChip` — selection.
- `AppEmptyState`, `AppShimmer` + `SkeletonBox`, `AppLoader` — empty / loading states.
- `AppTopSnackbar` — feedback; `AppPressable` — tap feedback.
- `Gap`, padding/radius extensions — spacing/clipping.

Names differ per project; the list above is a snapshot, the folder is the truth.

If a fit is 80% there → use the existing widget with the params it exposes. If not → extract a NEW widget in the right folder.

---

## Phase 4 — State Wiring (only when the screen has logic)

If the screen is dynamic (loading, fetches data, submits a form), wire it through Cubit per `flutter-clean-architecture` skill:

```dart
@RoutePage()
class MyView extends StatelessWidget with MyViewMixin {
  const MyView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<MyCubit>()..load(),
      child: BlocBuilder<MyCubit, MyState>(
        builder: (context, state) {
          return AppScaffold(
            title: AppStrings.myFeatureTitle,
            showBackButton: true,
            body: switch (state) {
              MyState(isLoading: true) => const MyListSkeleton(),
              MyState(errorMessage: final message?) => AppEmptyState(
                iconSvg: SvgEnum.icnInfo,
                title: AppStrings.myFeatureLoadErrorTitle,
                subtitle: message,
              ),
              _ => ListView.separated(
                padding: AppPaddingSize.large.vertical,
                itemCount: state.items.length,
                separatorBuilder: (_, _) => const Gap(AppSizes.medium),
                itemBuilder: (_, index) => MyItemCard(
                  item: state.items[index],
                  onTap: () => openItem(context, state.items[index]),
                ),
              ),
            },
          );
        },
      ),
    );
  }
}
```

A view whose state changes often, or whose cubit carries several concerns, scopes the builder: `buildWhen: (p, c) => p.items != c.items || p.isLoading != c.isLoading || p.errorMessage != c.errorMessage`, or `BlocSelector` per section. Card images pass a decode size matching the card, and list items carry `ValueKey(item.id)` when they can be removed or reordered. See "Rebuilds, lists and images" in `flutter-widget-architecture`.

What this shows:
- The view is the screen: one `build`, no `_MyViewBody` / `_Loading` / `_Content` private classes. `MyListSkeleton` and `MyItemCard` are **public** widgets in `widgets/`.
- Loading, error and data are all real UI (skeleton, `AppEmptyState`, list).
- `openItem` comes from `MyViewMixin` (`mixin/my_view_mixin.dart`) — the view holds no orchestration.
- The local `BlocProvider` is for a **route-scoped** cubit (`registerFactory`). An app-wide cubit is already provided at the root: read it with `BlocBuilder`, no provider here.

Don't invent state shapes here — match the project's Cubit + Equatable + copyWith pattern.

---

## Phase 5 — Code Generation Order

Strict order. Don't skip ahead.

1. **Constants first** — add any missing `AppColors` / `AppSizes` / `AppStrings` / `SvgEnum` / text-style entries.
2. **Reusable widgets** — extract anything that repeats, place under the right folder.
3. **Screen widget** — top-level view file using `AppScaffold` + your reusable widgets.
4. **State wiring** — Cubit + Repository per `flutter-clean-architecture` (if the screen is dynamic).
5. **ServiceLocator + providers** — register new Cubit / Service / Repository in the project's get_it file; an app-wide cubit goes into the root `MultiBlocProvider`, a route-scoped one gets a local `BlocProvider`.
6. **Route** — add to `app_router.dart` if this is a destination; rerun codegen if the project uses `auto_route` (checklist in `flutter-navigation`).
7. **Verify** — run `flutter analyze`, fix every warning.
8. **Compare with the mockup** — in every theme the project ships (one, here). If the project owner runs the app themselves, list what to check visually (paddings, gaps) instead of claiming it was verified.

---

## Phase 6 — Self-Check Checklist

Before declaring done:

- [ ] No inline `Color(0xFF…)` / `Colors.xxx` (incl. `Colors.white`/`Colors.black`) — every color from `AppColors`.
- [ ] No inline `TextStyle(...)` — every style from `AppTextStyle.xxx` (or the project's `AppTextStyles`/`TextTheme`).
- [ ] No raw user-facing strings — all from `AppStrings` / localization. No mock data hardcoded in a view.
- [ ] No `SizedBox(height: N)` for spacing — use `Gap(AppSizes.x)`.
- [ ] Padding via the extension + `AppPaddingSize`, or `AppPaddingSize.x.{all,horizontal,vertical}`; `.value` only for mixed sides. One-sided horizontal padding is `start`/`end`.
- [ ] Radius via `AppBorderType.x.circular` — never `BorderRadius.circular(<number>)` or radius from `AppSizes`.
- [ ] **No laundered magic numbers** — `static const double _iconSize = 24;` → `AppSizes.xxLarge`; recurring off-scale values → extend the scale.
- [ ] Icons via `SvgEnum.xxx.svgWidget()` with NO size/color overrides (unless required by design).
- [ ] No `InkWell` (no Material ripple) — the project's press wrapper (`AppPressable`) instead.
- [ ] Fluid widths use `Expanded` / `Flexible` / `double.infinity`.
- [ ] View is a flat top-to-bottom flow: no private widget classes, no `build*` extract-methods, no separate `*Screen`; reused/structural blocks are PUBLIC widgets in the right folder; many-data-params → a model.
- [ ] Loading / empty / error are real UI (skeleton, `AppEmptyState`), never a blank `SizedBox`.
- [ ] Transient sheet/form/picker state on the feature's single `Cubit` (draft/session fields), NOT a `ChangeNotifier` and NOT a second cubit; sheet/nav/snackbar choreography in the feature's `*_view_mixin.dart`; formatters in `core/extensions`; enum label/icon on the enum.
- [ ] Theme verified for what the project actually ships (single light theme here — no invented dark/`colorChoice`).
- [ ] State wiring follows `flutter-clean-architecture` (Cubit + Repository + ServiceLocator).
- [ ] One-sided padding / position / alignment is `start`/`end`; direction icons registered as mirroring.
- [ ] Icon-only tap targets carry a localized `semanticLabel`; icons exported as bare glyphs, `<filter>` stripped.
- [ ] Builder scoped with `buildWhen` / `BlocSelector`; long lists lazy and keyed; card images decoded at card size.
- [ ] States the frame did not show are implemented and listed in the hand-over notes.
- [ ] Only what was asked was changed; neighbours and existing design language untouched.
- [ ] **No narrating comments in any generated file** (the project's comment policy applies).
- [ ] `dart analyze` clean.

---

## Whole redesign or a new design system

When the input is a full design kit (tokens + components + screens), not one screen:

1. **Design system first, then stop.** Tokens (colour roles light/dark, spacing, radius, type scale), then the shared components with every state, then a gallery page (flutter-widget-architecture, Pattern F). Show it and wait for approval before any screen.
2. **Names match the design 1:1.** If the kit calls it `InfoBanner` / `StatusBadge` / `spacingL`, the code does too; a `docs/design/kit_mapping.md` table records every pair.
3. **Screens do not extend the kit.** A screen task that needs a missing component or token reports a **KIT GAP** (what, where in the design, closest existing piece) instead of building a one-off inside the feature. The kit change is its own step, with its gallery entry and tests.
4. **Data the design shows but the API does not have** goes in the hand-over as NEW DATA, wired behind a clearly named nullable field or left out; existing models are not reshaped to fit a mockup.
5. Tonal components (badges, banners, snackbars, status icons) take one tone enum (`neutral · success · warning · info · error · brand`) that maps to colour roles in one place.

## Phase 7 — Hand-over notes

End with a short list, not a narrative:

- **Tokens added**: each new color / size / text style / icon, with the design value it came from.
- **Mapped to nearest**: design values that had no exact token and what they became (`18 → AppSizes.large (16)`), so the owner can object.
- **Decided without a design**: every row of the Phase 1.4 table you filled yourself.
- **Mismatches**: where the design and the existing app, or the design and the data, disagree. Reported, not silently resolved.
- **Kit gaps**: components or tokens the screen needed and the kit lacks (see the redesign section).
- **To check on a device**: the paddings, gaps and states you could not see rendered.

---

## Common Figma-to-Flutter Patterns

### Card

The snippets use this project's names (`AppTextStyle` roles, `Gap`, `AppPaddingSize`, `AppBorderType`). In another project substitute its equivalents — the shape stays.

Use the project's card widget if one fits (`AppListCard` here). Otherwise a `Container` whose decoration references tokens only:

```dart
Container(
  padding: AppPaddingSize.large.all,
  decoration: BoxDecoration(
    color: AppColors.mainBgWhite,
    borderRadius: AppBorderType.large.circular,
    border: Border.all(color: AppColors.secondaryStroke),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(item.title, style: AppTextStyle.header3),
      const Gap(AppSizes.small),
      Text(item.description, style: AppTextStyle.caption2),
    ],
  ),
)
```

A card that repeats becomes a public widget (`widgets/my_item_card.dart`) taking a model, not a pile of strings.

### Input field

```dart
LabeledFormField(
  label: AppStrings.boardFormNameLabel,
  child: TextField(
    controller: cubit.formNameController,
    decoration: InputDecoration(hintText: AppStrings.boardFormNameHint),
  ),
)
```

Theme owns the fill color, border, radius, hint style. Only pass behavior + placeholder. The controller is a `final` field on the feature Cubit — the view never creates one.

### Filled button

```dart
AppElevatedButton(
  onPressed: state.formSession.canSubmit ? () => submitForm(context) : null,
  child: Text(AppStrings.continueLabel),
)
```

`submitForm` lives in the view mixin and runs the request through the app's blocking loader — no spinner inside the button.

### Bottom sheet (modal)

```dart
final picked = await AppBottomSheet.show<PickedValue>(
  context,
  title: AppStrings.pickerTitle,
  body: const PickerOptionsList(),
);
```

### Header + scrollable content + sticky bottom button

```dart
AppScaffold(
  title: AppStrings.featureTitle,
  showBackButton: true,
  applyBodyPadding: false,
  body: Column(
    children: [
      Expanded(
        child: SingleChildScrollView(
          padding: AppPaddingSize.large.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FeatureHero(data: state.hero),
              const Gap(AppSizes.large),
              FeatureDetails(data: state.details),
            ],
          ),
        ),
      ),
      AppBottomActions(
        child: AppElevatedButton(
          onPressed: () => onContinue(context),
          child: Text(AppStrings.continueLabel),
        ),
      ),
    ],
  ),
)
```

`FeatureHero` and `FeatureDetails` are public widgets in the feature's `widgets/` folder.

### Repeated list with separators

For a small, static list:
```dart
Column(
  spacing: AppSizes.medium,
  children: [for (final item in items) MyItemCard(item: item)],
)
```

For a dynamic list:
```dart
ListView.separated(
  itemCount: items.length,
  separatorBuilder: (_, _) => const Gap(AppSizes.medium),
  itemBuilder: (_, index) => MyItemCard(item: items[index]),
)
```

### Grid of cards

```dart
GridView.builder(
  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    crossAxisSpacing: AppSizes.medium,
    mainAxisSpacing: AppSizes.medium,
    childAspectRatio: MyGridCard.aspectRatio,
  ),
  itemBuilder: (_, index) => MyGridCard(item: items[index]),
  itemCount: items.length,
)
```

The aspect ratio belongs to the card (`static const double aspectRatio` on `MyGridCard`), not a bare `1.2` at the call site.

---

## Edge Cases & Tips

- **Figma "Auto Layout"** → `Row` / `Column` with `Gap` between children (or `spacing:`). Auto-layout's "Spacing between items" maps to the spacer value.
- **Figma "Fill Container"** → `Expanded`, `Flexible`, or `width: double.infinity`.
- **Figma "Hug Contents"** → `mainAxisSize: MainAxisSize.min`.
- **Figma opacity on a color** → add a new `AppColors` constant with the alpha channel: `Color(0x80FFFFFF)`.
- **Figma blur / glassmorphism** → `BackdropFilter` + `ImageFilter.blur(sigmaX: …, sigmaY: …)` inside a `ClipRRect`.
- **Figma variants on a component** → expose them as factory constructors (`AppCard.titleOnly(...)`, `AppCard.withImage(...)`) or as a public type enum (`AppButtonType.primary`). See `flutter-widget-architecture`.
- **Figma gradient** → `LinearGradient(colors: [AppColors.x, AppColors.y])` referencing `AppColors` only.
- **Figma shadow / scrim / overlay** → a named `AppColors` constant that already carries the alpha (`AppColors.shadowSoft`, `AppColors.scrim`): `BoxShadow(color: AppColors.shadowSoft, blurRadius: …)`. An inline `withOpacity(0.1)` or alpha hex is a magic color.
- **Figma masked image** → `ClipPath` + custom `CustomClipper` only if absolutely necessary; otherwise use `ClipRRect` / `ClipOval`.
- **Figma frame at a specific size** → don't hardcode width/height to the Figma frame size — that's the design canvas, not the device. Build responsive.
- **Two-mode mockups (light + dark side by side)** → only in a dual-theme project: diff the colors; map each side to `AppColors`; branch every difference via `context.colorChoice`. In a single-theme project implement the light frame and say the dark one was not built.
- **Pixel-precise measurements** → use the exact `AppSizes` constant if one exists, else the nearest; only add a new constant if the value recurs or the design system formally introduces it.
- **Off-scale font size / weight** → confirm with the user before adding a text style. Sometimes the mockup is a one-off mistake; sometimes it's a new tier.
- **Binding an existing screen to a backend** is not a redesign: do not change spacing, copy or layout while wiring data; report mismatches instead.

---

## ⛔ Final reminder

Read the project's actual widgets before writing new ones. Read the project's actual
colors / sizes / styles before adding new constants. Many designs LOOK new but are
85% reuse of what's already there. The skill that compounds is recognizing reuse.
