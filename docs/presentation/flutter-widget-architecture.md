---
name: flutter-widget-architecture
description: >-
  Reusable Flutter widget architecture mentality. Teaches AppScaffold, a token-based
  theme system matched to what the project ships (single light theme with static
  text styles, or light + dark with a ThemeExtension), factory-based widget variants,
  SVG enum icon system, and reusable component patterns, plus the rules that keep a
  screen fast, accessible and RTL-safe (scoped rebuilds, lazy lists, decode sizes,
  semantic labels and hit areas, directional layout, real loading/empty/error states).
  Use when creating new widgets, building screens, designing a theme system, setting
  up a Flutter project's UI architecture from scratch, reviewing a screen for jank /
  accessibility / RTL, OR when translating a UI mockup (Figma/screenshot) into
  Flutter code in an existing project.
---

# Flutter Widget Architecture — Reusable Skill

A project-agnostic mentality for building Flutter UI. Works for any project that
follows a `lib/app/common` + `lib/app/features` layout. If the project already
has equivalents for the patterns below, USE THE EXISTING ONES instead of inventing
new names.

---

## 🔴 NON-NEGOTIABLE RULES (read first)

1. **Comments say only what the code cannot.** Not section headers, not "what this does", not "TODO"s, not file-level docstrings. Views and view mixins normally carry none. A `///` on a **shared** widget's parameter is right when it states a contract or the reason behind a choice a caller would otherwise get wrong (when to turn `expandsHitArea` off, why a size is fixed). Follow the project's documented comment policy where it has one.
2. **NEVER hardcode colors, text styles, sizes, paddings, radii, or strings inline.** Always reference the project's constants / ThemeExtension / enums.
3. **NEVER write `Color(0xFF...)`, `Colors.xxx`, `TextStyle(...)`, `SizedBox(height: N)`, `EdgeInsets.all(N)`, `BorderRadius.circular(N)` inline** if the project already exposes a constant or extension for that value. This includes `Colors.white`/`Colors.black` — add a named `AppColors` constant instead.
4. **A renamed magic number is still a magic number.** `static const double _iconSize = 24;` does NOT satisfy rule 2/3 — it just launders a literal behind a name. If the value exists on the scale, use the token (`AppSizes.xxLarge`, not `_iconSize = 24`). If it is off-scale and recurs, extend the scale (see §2 AppSizes). Only keep a private const when the value is genuinely one-off AND non-tokenizable (a layout fudge offset), and even then prefer the nearest scale value. This is the single most common refactor in this codebase — get it right the first time.
5. **NEVER use `InkWell`.** No Material ripple unless explicitly designed for. Tappable UI goes through the project's press wrapper (`AppPressable(onTap:, child:)` here — scale feedback, optional haptic); a bare `GestureDetector` is for gestures that should give no press feedback.
6. **Match the project's theme reality — DETECT it in Step 0, don't assume.** Many projects (including this one) ship a **single light theme**: no `darkTheme`, no `context.isDark`, no `context.colorChoice`, and text styles are **plain `static const` on an `AppTextStyle` class** (`AppTextStyle.body1`) — NOT a `ThemeExtension`. (A *component* `ThemeExtension` for a custom widget Material has no theme for is still fine there, see §2.) In that case, ignore the dual-theme / ThemeExtension / `colorChoice` guidance below and use the static-const styles directly. Only author light+dark variants and use `colorChoice` if the project actually ships both themes. Check `app_theme.dart` and `main.dart` first.
7. **Discovery before creation.** Before writing a new widget, search `common/widgets/` for an existing one that already solves the problem.
8. **One-sided layout is directional.** `EdgeInsetsDirectional` / `start`-`end`, `PositionedDirectional`, `AlignmentDirectional`, `BorderRadiusDirectional`. Physical `left`/`right` only for screen geometry (map pins, crop frames, overlay followers) and inside an explicit `TextDirection.ltr` subtree (media timelines, a Latin wordmark). This holds even before the app ships an RTL locale: retrofitting is a repo-wide pass.
9. **An icon-only tap target has a semantic label and a 44×44 hit area.** Both come from the press wrapper, not from each call site (see §11).
10. **Loading, empty and error are three different, real UIs.** Never a blank `SizedBox`, never the empty state for a failed load, never a spinner that can spin forever.

---

## 🧭 Step 0 — Project Discovery (do this every time)

When you enter a project, locate these conventions BEFORE writing any UI code.
Read the actual files; do not assume names from this document. The project's
`CLAUDE.md` and its real files outrank this document — where they disagree with a
snippet here, follow the project and mention the mismatch.

```
lib/app/common/
├── constants/        → AppColors, AppSizes, AppPaddingSize, AppBorderType, AppTextStyle, AppStrings
├── enum[s]/          → SvgEnum (icon registry), cross-feature enums
├── theme/
│   ├── app_theme.dart        → lightTheme (+ darkTheme only if the project ships one)
│   └── custom_themes/        → per-widget ThemeData (appBar, buttons, …)
├── widgets/          → AppScaffold? buttons? cards? empty_state? loader? snackbar?
└── functions/        → AppFunctions (bootstrap helpers)

lib/core/extensions/
├── build_context_extensions.dart    → context.theme, context.width (+ isDark / colorChoice in dual-theme projects)
├── text_styles_extension.dart       → AppTextStyles ThemeExtension — dual-theme projects ONLY
└── widgets/
    ├── padding_extensions.dart      → .allPadding(), .symmetricPadding(), .onlyPadding()
    ├── radius_extensions.dart       → .circularRadius(), .horizontalRadius(), .verticalRadius()
    └── …
```

For each pattern below, check which variant the current project uses. **Match it.**
Do not introduce a parallel system.

**Two things to read before writing a line of UI** — they decide which half of this document applies:
- `app_theme.dart`: one theme or two? (Single light theme → skip "Dual-theme projects only" in §2 and every `colorChoice`.)
- `padding_extensions.dart`: what does the extension take? (Here it takes the `AppPaddingSize` enum, not a `double` — `.allPadding(AppPaddingSize.large)`.)

---

## 1) AppScaffold — Base Screen Wrapper (optional pattern)

Some projects have a single scaffold wrapper that enforces consistent screen structure.
If `lib/app/common/widgets/scaffold/app_scaffold.dart` exists → use it.
If not → write screens with `Scaffold` directly and add the project's existing
keyboard-dismiss helper (`AppKeyboard.dismiss` here) wrapped in `GestureDetector`.

When introducing `AppScaffold` to a project that doesn't have one, here is the contract:

```dart
class AppScaffold extends StatelessWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final bool hasAppBar;
  final bool applyBodyPadding;
  final Color? backgroundColor;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool? resizeToAvoidBottomInset;

  final String? title;
  final bool showBackButton;
  final VoidCallback? onBackTap;

  const AppScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.hasAppBar = true,
    this.applyBodyPadding = true,
    this.backgroundColor,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset,
    this.title,
    this.showBackButton = false,
    this.onBackTap,
  });

  @override
  Widget build(BuildContext context) {
    PreferredSizeWidget? effectiveAppBar;
    if (hasAppBar) {
      effectiveAppBar = appBar ?? PrimaryAppBar(title: title, showBackButton: showBackButton, onBackTap: onBackTap);
    }

    Widget effectiveBody = applyBodyPadding
        ? body.symmetricPadding(horizontal: AppPaddingSize.xLarge)
        : body;

    return GestureDetector(
      onTap: AppKeyboard.dismiss,
      child: Scaffold(
        appBar: effectiveAppBar,
        body: effectiveBody,
        backgroundColor: backgroundColor,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: bottomNavigationBar,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      ),
    );
  }
}
```

### Design notes
- `GestureDetector` wrapper dismisses the keyboard on outside taps.
- `applyBodyPadding` defaults to `true` so screens don't repeat horizontal padding.
- `hasAppBar` allows splash / onboarding intro screens without an appbar.
- Shortcut fields (`title`, `showBackButton`, `onBackTap`) forward to the project's primary appbar (`PrimaryAppBar` here — use whichever name exists).
- The project's real `AppScaffold` may carry more (safe-area flags, `actions`, status-bar styling). Read it; the snippet above is the minimum contract, not a replacement.
- Custom `appBar:` overrides shortcut fields for non-standard headers (progress, custom layout).

### Usage

```dart
AppScaffold(
  title: 'Settings',
  showBackButton: true,
  body: Column(children: [...]),
)

AppScaffold(
  appBar: ProgressHeader(progress: 0.5, onBack: () { /* ... */ }),
  body: Column(children: [...]),
)

AppScaffold(
  hasAppBar: false,
  applyBodyPadding: false,
  body: CustomScrollView(slivers: [...]),
)
```

---

## 2) Theme System Architecture

Layer 1 (constants + token enums) applies to EVERY project. Layers 2–4 are written for a project that ships **light + dark**; a single-theme project keeps only the `light…` half of each and uses plain static text styles instead of Layer 3 (see "Single-theme projects" right after Layer 1).

### Folder Layout (target, dual-theme)

```
lib/app/common/
├── constants/
│   ├── app_colors.dart        # raw Color constants (single source for ALL colors)
│   ├── app_sizes.dart         # raw double constants (xxSmall → xxHuge)
│   ├── app_strings.dart       # raw string constants (or use a localization key registry)
│   └── app_svgs.dart          # asset path constants (optional if SvgEnum exists)
├── enum/
│   └── svg_enum.dart          # icon registry (preferred over raw paths)
└── theme/
    ├── app_theme.dart                       # lightTheme + darkTheme
    └── custom_themes/
        ├── app_appbar_theme.dart            # light + dark AppBarTheme
        ├── app_text_theme.dart              # light + dark TextTheme slot mapping
        ├── app_text_form_field_theme.dart   # light + dark InputDecorationTheme
        ├── app_eleveted_button_theme.dart   # light + dark ElevatedButtonThemeData
        ├── app_switch_theme.dart
        ├── app_divider_theme.dart
        ├── app_bottom_sheet_theme.dart
        ├── app_bottom_navigation_theme.dart
        └── app_floating_action_button_theme.dart

lib/core/extensions/
├── text_styles_extension.dart   # AppTextStyles extends ThemeExtension (light + dark)
├── app_color_roles.dart         # AppColorRoles extends ThemeExtension (light + dark)
└── build_context_extensions.dart
```

### Layer 1 — Constants (pure values, no Flutter dependencies beyond `Color`)

`AppColors` is a `final class` holding every color the design ships:

```dart
import 'package:flutter/material.dart';

final class AppColors {
  static const Color tealGreen = Color(0xff2F7E83);
  static const Color graniteGray = Color(0xff686D6F);
  static const Color jetBlack = Color(0xff2B3032);
  static const Color ghostWhite = Color(0xffF6FAFC);
  static const Color charcoalGreen = Color(0xFF1C1E1D);
  // …add every distinct color from the design system
}
```

`AppSizes` is a `final class` with raw doubles:

```dart
final class AppSizes {
  static const double xxSmall = 2;
  static const double xSmall = 4;
  static const double small = 8;
  static const double medium = 12;
  static const double large = 16;
  static const double xLarge = 20;
  static const double xxLarge = 24;
  static const double huge = 32;
  static const double xHuge = 40;
  static const double xxHuge = 48;
}
```

> **A token is semantic or it is a magic number with a name.** `AppSizes.s77` used once, `cardExtent = 236`, `navBarHeight = 60` are still literals. Number-named off-scale tokens are acceptable only while they recur; one used in a single place folds into the nearest scale value or becomes a semantic name owned by the widget that needs it.
>
> **Scale completeness.** When the design repeatedly uses an off-scale value (`56`, `64`, image heights `140`/`160`), the fix is NOT a private `static const double _x = 64;` in every widget — that just spreads the literal. **Add the value to `AppSizes`** following the project's naming for off-scale values (this project names them by number: `AppSizes.s56`, `AppSizes.s64`, `AppSizes.s160`) so it is reusable. A private const is acceptable only for a value that is not a size token at all — an opacity, an aspect ratio, a duration, a one-off layout fraction — and its name must say what it is (`_dimmedOpacity`, `_coverAspectRatio`), since no comment will.

### Companion token systems (this project ships both — USE them, don't bypass)

Beyond `AppSizes`, this project defines two dedicated token enums. Discover them in `lib/app/common/constants/` and prefer them over raw `EdgeInsets` / `BorderRadius`:

**`AppPaddingSize`** — the canonical padding token. Each case carries a value plus `.all` / `.horizontal` / `.vertical` getters returning `EdgeInsets`:

```dart
enum AppPaddingSize { none(0), xxSmall(2), xSmall(4), small(8), medium(12), large(16), xLarge(20), xxLarge(24), huge(32), xHuge(40), xxHuge(48);
  const AppPaddingSize(this.value);
  final double value;
  EdgeInsets get all => EdgeInsets.all(value);
  EdgeInsets get horizontal => EdgeInsets.symmetric(horizontal: value);
  EdgeInsets get vertical => EdgeInsets.symmetric(vertical: value);
}
```

**`AppBorderType`** — the canonical radius token (its own scale, distinct from `AppSizes`). Use it for ALL corner radii — radius is NOT an `AppSizes` concern in this project:

```dart
enum AppBorderType { xxSmall(4), xSmall(6), small(8), medium(12), large(16), xLarge(24), pill(100);
  const AppBorderType(this.value);
  final double value;
  BorderRadius get circular => BorderRadius.circular(value);
  BorderRadius get top => /* topLeft+topRight */;
  BorderRadius get bottom => /* bottomLeft+bottomRight */;
}
```

→ `borderRadius: AppBorderType.large.circular` (NOT `BorderRadius.circular(16)` and NOT `BorderRadius.circular(AppSizes.large)`).

### Single-theme projects (this project)

No `darkTheme`, no `context.isDark`, no `context.colorChoice`, no text-style or color `ThemeExtension`. Text styles are plain `static const` members of `AppTextStyle`, named by **role** (`header0..3`, `body0..2`, `subheader1..3`, `caption1..3`, `captionLink`, `buttonAccent`, `tabbarActive`/`tabbarPassive`), and a color variant is a `copyWith`:

```dart
Text(AppStrings.boardsTitle, style: AppTextStyle.header3)
Text(subtitle, style: AppTextStyle.caption2.copyWith(color: AppColors.tertiaryColor))
```

The per-widget theme files of Layer 2 still exist, with only their `light…` member. Skip Layer 3, and never write a `dark…` variant "for later".

A **component `ThemeExtension`** is legitimate in a single-theme project too: a custom widget Material has no theme slot for (a segmented control, a rating bar) keeps its colours, text styles, paddings and radii in one `ThemeExtension<AppXTheme>` with a `light` instance, registered in `ThemeData.extensions`, read by the widget as `context.theme.extension<AppXTheme>() ?? AppXTheme.light`. Precedent here: `AppSegmentedControlTheme`.

### `ColorScheme` — every project, single theme included

`ThemeData` without a `colorScheme` falls back to Material 3's default purple seed. Every Material part whose colour nobody set (text cursor, selection handles, progress and refresh indicators, date picker, switches, focus rings) then shows purple, and the codebase fills up with per-call fixes (`cursorColor: AppColors.cta` in eleven places). Set it once:

```dart
static ThemeData lightTheme = ThemeData(
  useMaterial3: true,
  colorScheme: const ColorScheme.light(
    primary: AppColors.ctaColor,
    onPrimary: AppColors.mainBgWhite,
    surface: AppColors.mainBgWhite,
    onSurface: AppColors.primaryText,
    error: AppColors.errorColor,
    outline: AppColors.stroke,
  ),
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: AppColors.ctaColor,
    selectionHandleColor: AppColors.ctaColor,
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.ctaColor),
  // …per-widget themes, extensions
);
```

- Map the roles from the existing `AppColors`; do not invent colours.
- A per-call `color:` / `cursorColor:` then exists only where the design differs from the theme (a transparent cursor in an OTP box, a white spinner on a photo).
- Using `ColorScheme.fromSeed` produces tones the designer never chose; prefer an explicit scheme.

### Layer 2 — Per-Widget Themes (dual-theme: light + dark always paired)

Every component that ships visual variants between modes lives in its own theme file
with BOTH `light…` and `dark…` static getters. Pattern:

```dart
class AppElevatedButtonTheme {
  AppElevatedButtonTheme._();

  static final ElevatedButtonThemeData lightElevatedButtonTheme = ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.tealGreen,
      foregroundColor: AppColors.ghostWhite,
      shape: RoundedRectangleBorder(borderRadius: AppBorderType.large.circular),
      minimumSize: const Size(double.infinity, AppSizes.s52),
      elevation: 0,
    ),
  );

  static final ElevatedButtonThemeData darkElevatedButtonTheme = ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.tealGreen,
      foregroundColor: AppColors.ghostWhite,
      shape: RoundedRectangleBorder(borderRadius: AppBorderType.large.circular),
      minimumSize: const Size(double.infinity, AppSizes.s52),
      elevation: 0,
    ),
  );
}
```

### Layer 3 — Text Styles via `ThemeExtension` (dual-theme projects only)

Material's `TextTheme` has only ~15 slots — too few for real projects.
Use a `ThemeExtension` for the full text-style catalog, with static `light` and `dark`
instances so the same style key resolves to the right color per mode.

```dart
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  final TextStyle medium36;
  final TextStyle medium24;
  final TextStyle medium18;
  final TextStyle medium16;
  final TextStyle medium14;
  final TextStyle medium12;
  final TextStyle regular18;
  final TextStyle regular16;
  final TextStyle regular14;
  final TextStyle regular12;
  final TextStyle regular11;
  final TextStyle semiBold18;
  final TextStyle semiBold16;
  final TextStyle semiBold14;
  final TextStyle bold24;
  final TextStyle bold14;
  final TextStyle bold13;
  final TextStyle bold11;
  final TextStyle bold10;
  final TextStyle error;

  const AppTextStyles({
    required this.medium36, required this.medium24, required this.medium18,
    required this.medium16, required this.medium14, required this.medium12,
    required this.regular18, required this.regular16, required this.regular14,
    required this.regular12, required this.regular11,
    required this.semiBold18, required this.semiBold16, required this.semiBold14,
    required this.bold24, required this.bold14, required this.bold13,
    required this.bold11, required this.bold10,
    required this.error,
  });

  static const AppTextStyles light = AppTextStyles(
    medium36: TextStyle(fontSize: 36, fontWeight: FontWeight.w500, color: AppColors.jetBlack),
    // …all styles with light-mode color defaults
    error: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.fireRed),
  );

  static const AppTextStyles dark = AppTextStyles(
    medium36: TextStyle(fontSize: 36, fontWeight: FontWeight.w500, color: AppColors.ghostWhite),
    // …all styles with dark-mode color defaults
    error: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.fireRed),
  );

  @override
  AppTextStyles copyWith({ /* every field optional */ }) => /* … */;

  @override
  AppTextStyles lerp(ThemeExtension<AppTextStyles>? other, double t) {
    if (other is! AppTextStyles) return this;
    return AppTextStyles(medium36: TextStyle.lerp(medium36, other.medium36, t)!, /* …every field */);
  }
}
```

`lerp` interpolates every field (`TextStyle.lerp`, `Color.lerp`, `EdgeInsets.lerp`, `lerpDouble`). Returning `this` makes a light ↔ dark switch (which `MaterialApp` animates) jump at the end of the transition instead of fading.

### Layer 3b — Semantic colour roles via `ThemeExtension` (dual-theme projects only)

Material's `ColorScheme` covers brand and surface roles (`primary`, `surface`, `error`, `outline`…). Roles it lacks (`success`, `warning`, `info`, card background, shimmer base / highlight, a badge colour) go in one colour extension with a `light` and a `dark` instance, so a widget names the **role** and the theme picks the value:

```dart
@immutable
class AppColorRoles extends ThemeExtension<AppColorRoles> {
  const AppColorRoles({required this.success, required this.warning, required this.cardBackground, required this.shimmerBase, required this.shimmerHighlight});

  final Color success;
  final Color warning;
  final Color cardBackground;
  final Color shimmerBase;
  final Color shimmerHighlight;

  static const light = AppColorRoles(success: AppColors.green600, warning: AppColors.amber600, cardBackground: AppColors.white, shimmerBase: AppColors.gray100, shimmerHighlight: AppColors.gray50);
  static const dark = AppColorRoles(success: AppColors.green400, warning: AppColors.amber400, cardBackground: AppColors.gray900, shimmerBase: AppColors.gray800, shimmerHighlight: AppColors.gray700);

  @override
  AppColorRoles copyWith({Color? success, Color? warning, Color? cardBackground, Color? shimmerBase, Color? shimmerHighlight}) => /* … */;

  @override
  AppColorRoles lerp(ThemeExtension<AppColorRoles>? other, double t) {
    if (other is! AppColorRoles) return this;
    return AppColorRoles(success: Color.lerp(success, other.success, t)!, /* …every field */);
  }
}

// context.appColors.success, context.appColors.shimmerBase
```

- `brandPrimary` and friends are **not** extension fields: they are `colorScheme.primary` / `secondary`.
- Raw palette values stay in `AppColors`; the extension only maps roles to them per mode.
- With roles in place, `colorChoice` is for what is not a colour role: an asset path, an icon variant, a one-off image.

### Naming Convention for Text Styles
`{weight}{size}` for the primary-color variant.
`{weight}{size}{ColorSuffix}` only when a non-primary color variant is needed.
- weight: `regular` (w400), `medium` (w500), `semiBold` (w600), `bold` (w700), `extraBold` (w800)
- ColorSuffix examples: `Silver`, `Gray`, `Red`, `White` — applied ONLY when the design uses a non-primary text color that recurs.

Map the most-used styles to TextTheme slots for Material widget compatibility:

```dart
class AppTextTheme {
  AppTextTheme._();

  static TextTheme lightTextTheme = TextTheme(
    headlineLarge: AppTextStyles.light.bold24,
    headlineMedium: AppTextStyles.light.medium36,
    titleLarge: AppTextStyles.light.medium18,
    titleMedium: AppTextStyles.light.medium16,
    bodyLarge: AppTextStyles.light.regular18,
    bodyMedium: AppTextStyles.light.regular16,
    bodySmall: AppTextStyles.light.regular14,
    labelLarge: AppTextStyles.light.semiBold16,
    labelMedium: AppTextStyles.light.bold14,
    labelSmall: AppTextStyles.light.bold11,
  );

  static TextTheme darkTextTheme = TextTheme(
    headlineLarge: AppTextStyles.dark.bold24,
    headlineMedium: AppTextStyles.dark.medium36,
    titleLarge: AppTextStyles.dark.medium18,
    titleMedium: AppTextStyles.dark.medium16,
    bodyLarge: AppTextStyles.dark.regular18,
    bodyMedium: AppTextStyles.dark.regular16,
    bodySmall: AppTextStyles.dark.regular14,
    labelLarge: AppTextStyles.dark.semiBold16,
    labelMedium: AppTextStyles.dark.bold14,
    labelSmall: AppTextStyles.dark.bold11,
  );
}
```

### Layer 4 — Theme Composition (drop `darkTheme` in a single-theme project)

```dart
class AppTheme {
  AppTheme._();

  static ThemeData lightTheme = ThemeData(
    fontFamily: 'Aleo',
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: AppColorSchemes.light, // explicit ColorScheme, see "ColorScheme — every project"
    scaffoldBackgroundColor: AppColors.ghostWhite,
    appBarTheme: AppAppBarTheme.lightAppBarTheme,
    textTheme: AppTextTheme.lightTextTheme,
    elevatedButtonTheme: AppElevatedButtonTheme.lightElevatedButtonTheme,
    inputDecorationTheme: AppTextFormFieldTheme.lightInputDecorationTheme,
    switchTheme: AppSwitchTheme.lightSwitchTheme,
    bottomSheetTheme: AppBottomSheetTheme.lightBottomSheetTheme,
    extensions: const <ThemeExtension<dynamic>>[AppTextStyles.light, AppColorRoles.light],
  );

  static ThemeData darkTheme = ThemeData(
    fontFamily: 'Aleo',
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: AppColorSchemes.dark,
    scaffoldBackgroundColor: AppColors.charcoalGreen,
    appBarTheme: AppAppBarTheme.darkAppBarTheme,
    textTheme: AppTextTheme.darkTextTheme,
    elevatedButtonTheme: AppElevatedButtonTheme.darkElevatedButtonTheme,
    inputDecorationTheme: AppTextFormFieldTheme.darkInputDecorationTheme,
    switchTheme: AppSwitchTheme.darkSwitchTheme,
    bottomSheetTheme: AppBottomSheetTheme.darkBottomSheetTheme,
    extensions: const <ThemeExtension<dynamic>>[AppTextStyles.dark, AppColorRoles.dark],
  );
}
```

---

## 3) Accessing the Theme in UI

This project (single light theme, token enums):

```dart
Text('Hello', style: AppTextStyle.header3)
Text('Hello', style: AppTextStyle.caption2.copyWith(color: AppColors.tertiaryColor))

const Gap(AppSizes.large)

SomeWidget().allPadding(AppPaddingSize.large)
SomeWidget().symmetricPadding(horizontal: AppPaddingSize.large)
SomeWidget().onlyPadding(top: AppPaddingSize.medium, start: AppPaddingSize.small)
ListView(padding: AppPaddingSize.large.horizontal)

borderRadius: AppBorderType.large.circular
```

A dual-theme project with a `ThemeExtension` reads styles and branches like this instead:

```dart
final styles = context.theme.extension<AppTextStyles>()!;
Text('Hello', style: styles.semiBold16);
final cardColor = context.appColors.cardBackground;      // a colour role → the extension
final accent = context.theme.colorScheme.primary;          // a Material role → ColorScheme
final logo = context.colorChoice(light: SvgEnum.logoDark, dark: SvgEnum.logoLight); // not a colour role
```

> **Spacing rule:** This project uses `Gap` from the `gap` package: `const Gap(AppSizes.large)`. NEVER use `SizedBox(height: N)` for between-element spacing. (`SizedBox(width:/height:)` is fine for genuinely *sizing a box*, not spacing.)
> **Padding rule.** Padding is an `AppPaddingSize` concern — not `AppSizes`, not a number:
>   - Wrapping a widget → the extension, which takes the enum: `widget.symmetricPadding(horizontal: AppPaddingSize.large)` / `.allPadding(AppPaddingSize.large)` / `.onlyPadding(top: AppPaddingSize.small)`.
>   - Need an `EdgeInsets` *value* (e.g. `ListView.padding`, `Container.padding`) for a single axis or all sides equal → the enum getter: `AppPaddingSize.large.horizontal` / `.vertical` / `.all`.
>   - **Mixed sides** as a value → `EdgeInsets.symmetric(horizontal: AppPaddingSize.large.value, vertical: AppPaddingSize.small.value)` / `EdgeInsetsDirectional.only(...)`. `.value` is legitimate ONLY here.
>   - **NEVER** rebuild a getter by hand: `EdgeInsets.symmetric(horizontal: AppPaddingSize.xLarge.value)` is exactly `AppPaddingSize.xLarge.horizontal`.
>   - **RTL:** one-sided horizontal padding is `start`/`end` (`onlyPadding(start:, end:)`, `EdgeInsetsDirectional`), never physical `left`/`right` — unless the layout is explicitly `TextDirection.ltr`.
> **Radius rule:** Use the `AppBorderType` token: `borderRadius: AppBorderType.large.circular` (or `.top` / `.bottom` for partial rounding). Do NOT use `BorderRadius.circular(<number>)` and do NOT pull radius from `AppSizes` — radius has its own scale in this project.

---

## 4) BuildContext Extensions

```dart
extension ContextExtension on BuildContext {
  ThemeData get theme => Theme.of(this);
  double get height => MediaQuery.sizeOf(this).height;
  double get width => MediaQuery.sizeOf(this).width;
  EdgeInsets get viewInsets => MediaQuery.viewInsetsOf(this);
  bool get isDark => theme.brightness == Brightness.dark;
  T colorChoice<T>({required T light, required T dark}) => isDark ? dark : light;
  AppColorRoles get appColors => theme.extension<AppColorRoles>()!;
}
```

`isDark`, `colorChoice<T>` and `appColors` exist ONLY in a dual-theme project. Colours go through `colorScheme` or `appColors`; `colorChoice` branches what is not a colour role (an icon, an asset path, an image). A single-theme project's extension stops at `theme` / `height` / `width` / `viewInsets` — do not add the other two.

---

## 5) SVG Icon System

Every icon is registered as an enum case. Never call `SvgPicture.asset('path')` directly in widgets.

```dart
enum SvgEnum {
  icnMessage('icn_message'),
  icnInfo('icn_info'),
  icnChevronRight('icn_chevron_right'),
  icnSearch('icn_search'),
  icnLeftArrow('icn_left_arrow');

  const SvgEnum(this.value);
  final String value;
  String get svgPath => 'assets/svg/$value.svg';
}

extension SvgEnumX on SvgEnum {
  Widget svgWidget({double? height, double? width, Color? color, BoxFit? fit}) {
    return SvgPicture.asset(
      svgPath,
      height: height,
      width: width,
      fit: fit ?? BoxFit.contain,
      colorFilter: color != null ? ColorFilter.mode(color, BlendMode.srcIn) : null,
    );
  }
}
```

### Rule
Call `SvgEnum.icnMessage.svgWidget()` with **no parameters** by default — the asset carries its intrinsic size and color. One icon = ONE asset: when the same icon is needed at another size or tint, pass `height`/`width`/`color` from tokens rather than exporting a second file.

For theme-dependent icons in a dual-theme project, branch with `colorChoice`:
```dart
context.colorChoice(light: SvgEnum.icnSettingsLight, dark: SvgEnum.icnSettingsDark).svgWidget()
```

---

## 6) Widget Design Patterns

### Pattern A — Factory Constructors for Visual Variants

When a widget has multiple visually distinct modes sharing the same base layout, use **named factory constructors**. Each factory is self-documenting and gets only the params it needs.

```dart
class AppCard extends StatelessWidget {
  const AppCard._({required this.title, this.description, this.imagePath, this.variant});
  final String title;
  final String? description;
  final String? imagePath;
  final _AppCardVariant? variant;

  factory AppCard.titleOnly({required String title}) =>
      AppCard._(title: title, variant: _AppCardVariant.titleOnly);

  factory AppCard.withDescription({required String title, required String description}) =>
      AppCard._(title: title, description: description, variant: _AppCardVariant.withDescription);

  factory AppCard.profile({required String title, required String imagePath}) =>
      AppCard._(title: title, imagePath: imagePath, variant: _AppCardVariant.profile);

  @override
  Widget build(BuildContext context) { /* … */ }
}

enum _AppCardVariant { titleOnly, withDescription, profile }
```

### Pattern B — Enum-Based Type Switching for Color Variants

Same layout, different color schemes → expose a public type enum.

```dart
enum AppButtonType { primary, secondary, danger }

class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.text, required this.onPressed, this.type = AppButtonType.primary});
  final String text;
  final VoidCallback? onPressed;
  final AppButtonType type;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (type) {
      AppButtonType.primary   => (AppColors.tealGreen, AppColors.ghostWhite),
      AppButtonType.secondary => (AppColors.ghostWhite, AppColors.tealGreen),
      AppButtonType.danger    => (AppColors.fireRed, AppColors.ghostWhite),
    };
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(backgroundColor: bg, foregroundColor: fg),
      child: Text(text),
    );
  }
}
```

### Pattern C — Static `show()` for Modals

Bottom sheets, dialogs, and pickers expose a static `show()` so the call site is one line. The shared shell takes the content as widgets:

```dart
class AppBottomSheet extends StatelessWidget {
  static Future<T?> show<T>(
    BuildContext context, {
    String? title,
    required Widget body,
    Widget? bottomActions,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => /* header + body + bottomActions */,
    );
  }
}
```

A feature sheet is a class with its own static `show()` that delegates to the shell:

```dart
class DiscoverFiltersSheet {
  static Future<void> show(BuildContext context, {required DiscoverCubit cubit}) {
    return AppBottomSheet.show<void>(
      context,
      title: AppStrings.discoverFiltersTitle,
      body: BlocBuilder<DiscoverCubit, DiscoverState>(
        bloc: cubit,
        buildWhen: (p, c) => p.draftFilter != c.draftFilter,
        builder: (_, state) => /* sections read state.draftFilter */,
      ),
    );
  }
}
```

When the sheet holds **transient editing state** (a filter draft, a guest counter, form fields), that state lives as a `draftX` field on **the feature's single Cubit**; the sheet receives the cubit and binds with `BlocBuilder(bloc: cubit, buildWhen: …)` — see "Transient UI state" in `flutter-clean-architecture`. Do **NOT** use a `ChangeNotifier`/`ValueNotifier` controller, and do NOT create a second `XFiltersCubit` for a sheet that belongs to the feature. A picker shared by several features (date, country, location) keeps its cubit next to the widget in `common/`.

### Pattern D — DecorationContainer Helper

When many widgets share the same container shell (background + border + radius + padding), extract a `DecorationContainer` wrapper:

```dart
class DecorationContainer extends StatelessWidget {
  const DecorationContainer({
    super.key,
    required this.child,
    required this.decoration,
    this.padding,
    this.height,
    this.minHeight,
  });
  final Widget child;
  final BoxDecoration decoration;
  final EdgeInsetsGeometry? padding;
  final double? height;
  final double? minHeight;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        constraints: minHeight != null ? BoxConstraints(minHeight: minHeight!) : null,
        decoration: decoration,
        padding: padding,
        child: child,
      );
}
```

Skip this if the project already has a card widget that does the job (`AppListCard` here).

### Pattern E — Tap Feedback

Default: the project's press wrapper — `AppPressable(onTap: …, child: …)` here (scale-on-press, optional `haptic:` for meaningful moments only). Use a bare `GestureDetector` when the gesture should give no press feedback (drag, background tap-to-dismiss). `InkWell` only when the design specifically calls for Material ripple.

---

### Pattern F — A gallery of the shared widgets

A debug-only gallery route (or a `widgetbook` package in a separate target) renders every shared widget in every state: enabled / disabled / pressed / loading, empty / error, long text, RTL, largest text scale. It is where a designer reviews the kit without walking through the app, and where a regression is seen before a screen ships.

- Every state in the gallery is also a widget test (or a golden where the look itself is the contract).
- The gallery lives outside the release build (a `kDebugMode` route or its own entry point), never behind a hidden tap in production.
- A design-to-code table (`docs/design/kit_mapping.md`: design component → widget, design token → constant) keeps the two vocabularies aligned; update it in the same change that adds a component or token.

---

## 7) Widget Folder Structure (suggested)

```
lib/app/common/widgets/
├── scaffold/             # AppScaffold (if used)
├── app_bar/              # PrimaryAppBar, progress headers
├── buttons/              # AppElevatedButton, AppOutlinedButton, AppPillButton
├── text_field/           # LabeledFormField, AppMultilineTextField, picker fields
├── cards/                # AppListCard, SelectableListCard
├── container/            # GradientContainer, etc.
├── dropdown/             # AppDropdown
├── cuppertino/           # CupertinoPicker, ActionSheet
├── picker/               # CupertinoDatePickerField, JuzSuraAyahPicker, …
├── bottom_sheet/         # AppBottomSheet + scoped variants
├── dialog/               # AppConfirmDialog, AppSuccessDialog
├── progress_ring/        # CircularProgress rings
├── segmented_control/    # AppSegmentedControl
├── checkbox/             # AppCheckbox, AppCircleCheckbox
├── switch/               # AppSwitch (if needed alongside ThemeData switchTheme)
├── chip/                 # CustomChip
├── tabbar/               # AppTabBar
├── divider/              # AppDivider
├── selection_list/       # AppSelectionList
├── listview/             # AppListView
├── gradient_background/  # ScaffoldGradient
├── custom_cache_network_image/
├── empty_state/          # AppEmptyState
├── loader/               # AppLoader, shimmer skeletons, blocking loader
├── snackbar/             # AppTopSnackbar
└── scrollbar/            # SimpleScrollBar
```

This is a suggested shape, not the project's inventory — `ls lib/app/common/widgets/` is the source of truth.

### Naming
- File: `snake_case.dart` (e.g., `app_button.dart`).
- Class: `PascalCase` with `App` prefix for common widgets (`AppButton`, `AppCard`).
- One **public** widget per file. In a **feature**, no private widget classes — the single exception is one `_XSheetBody` inside a sheet file, when the sheet's static `show()` needs a widget to build. A sub-part worth a class is worth its own public file.
- A file under **`common/widgets/`** may keep private building blocks that only it uses (`_DayCell` inside `app_calendar.dart`). Promote one to a public file the moment a second file needs it.
- **`StatefulWidget` is for self-contained widget machinery**: an `AnimationController`, a gallery's `PageController` and page index, overlay links, an input's internal controller that nothing outside reads. Route views are never stateful, and state another widget or the cubit needs to read does not live in a `State`.
- A stateful widget disposes everything it creates, creates nothing in `build`, and handles `didUpdateWidget` when a controller depends on a constructor parameter.
- Group by **function**, not by Stateless/Stateful.

### Feature widgets vs common widgets
- Reused across ≥2 features → `lib/app/common/widgets/<category>/`.
- Used only inside one feature → `lib/app/features/presentation/<feature>/widgets/`.

---

## 8) State Management (agnostic)

This skill does not pick a state manager — match what the project already uses:

- **Cubit / Bloc** (`flutter_bloc`): `lib/app/features/presentation/<feature>/cubit/<feature>_cubit.dart` + `_state.dart`. View consumes via `BlocBuilder` / `BlocConsumer`.
- **Riverpod**: providers under `data/providers/`, screens consume with `ConsumerWidget` / `ref.watch`.
- **Provider / GetIt + ChangeNotifier**: services via `GetIt`, view layer via `ChangeNotifierProvider`.

**Rule**: Whatever the project uses, follow the existing feature scaffolding. Do not introduce a parallel state-management system.

---

## 9) Responsive & Layout Defaults

- Stretchable content → `Expanded` / `Flexible` / `width: double.infinity`. Never hardcode pixel widths for fluid content.
- Use `ConstrainedBox` for min/max constraints.
- Use `LayoutBuilder` only when parent dimensions are genuinely needed.
- Fixed sizes ARE fine for: icons, avatars, button heights, specific design tokens.
- Default screen layout for "header + scrollable middle + sticky bottom":
  ```dart
  Scaffold(
    appBar: …,
    body: Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(children: [...]).symmetricPadding(horizontal: AppPaddingSize.large),
          ),
        ),
        SafeArea(child: AppButton(text: '…', onPressed: () { /* … */ }).symmetricPadding(horizontal: AppPaddingSize.large)),
      ],
    ),
  )
  ```

---

## 10) Rebuilds, lists and images — keeping a screen fast

These are the causes of jank that actually showed up in a 140k-line app; check them when writing a screen, not after a complaint.

**Scope every builder to its slice.**
- A `BlocBuilder` / `BlocConsumer` at the top of a view has a `buildWhen`, or the view reads slices with `BlocSelector` / `context.select`. A feature cubit holds several concerns (feed + filter draft + form session); without scoping, a chip tap in a sheet rebuilds the feed behind it.
- `context.watch<XCubit>()` in a widget subscribes it to the whole state. Use `context.select((XCubit c) => c.state.field)`.
- When "everything except one noisy field" is the condition, put a comparison helper on the state and use it in `buildWhen`:
  ```dart
  bool differsBeyondDraftFilter(HotelsState other) =>
      copyWith(draftFilter: other.draftFilter) != other;
  ```
- High-frequency values (playback position, pinch zoom, scroll offset, typing presence, a carousel index, a measured header height, search text typed in a pushed screen that shares the cubit) never rebuild a whole view: select them in the one widget that draws them, or quantise them in the cubit before emitting.
- Derived lists (tiles mapped from results) are computed once in the cubit or state, not in a getter that re-maps on every read.

**Nothing heavy in `build`.** No sorting / filtering / mapping of large lists, no `RegExp`, `DateFormat`, `NumberFormat` or `TextPainter` construction per build. Derive once in the cubit or model (`Comment.textParts` computed once per comment), or cache keyed by the inputs.

**Lists are lazy.** A list that can exceed a screenful is `ListView.builder` / `SliverList` / `GridView.builder`. Not `SingleChildScrollView` + `Column` of mapped children, not `shrinkWrap: true` inside another scrollable. Items that can be removed or reordered carry a `ValueKey(id)`, pages of a feed too.

**Images decode at the size they are drawn.** A card thumbnail passes a decode size (`cacheWidth` / the project's thumbnail variant), or a full-resolution photo is decoded per card and memory climbs with scroll. Reading an image's aspect ratio does not need a full-size decode.

**Layers cost.** `Opacity` on a large subtree, `ClipRRect` with anti-alias on scrolling children, and `BackdropFilter` each force an offscreen layer. Prefer a colour with alpha over `Opacity` for a solid, keep blur surfaces small and out of long lists, and measure on a mid-range Android device before shipping glass effects over video.

**Isolate what animates.** A shimmer, a progress ring or a marker layer that repaints every frame sits behind a `RepaintBoundary` so it does not repaint its surroundings.

**Media is a budget.** Video players and camera controllers are native resources: only the visible one plays, neighbours are released when the feed is not visible, and a pool is capped (see `flutter-lifecycle-safety`).

---

## 11) Accessibility, text scale and RTL

**Press wrapper owns semantics and hit area.** The project's press wrapper takes the label and enforces the minimum target, so call sites cannot forget:

```dart
AppPressable(
  semanticLabel: AppStrings.a11yClose,   // icon-only buttons; text buttons read their own text
  onTap: onClose,
  child: SvgEnum.icnClose.svgWidget(),
)
```

- A wrapper with a `semanticLabel` expands its hit area to 44×44 without changing layout. Turn that off (`expandsHitArea: false`) for a small control that sits **inside** another target or a text field (the × on a chip, the clear button at the end of an input), so it does not steal the surrounding taps.
- A bare `GestureDetector` around an icon is a bug twice: no label, no feedback. The same holds for tappable cards, rows and select fields: every tap target goes through the press primitive; `GestureDetector` is for drags, scales and background taps.
- Labels are localized strings, grouped under their own key namespace (`common.a11y.*`).

**Text scale.** Clamp once at the app root (`MediaQuery.withClampedTextScaling`, around 1.3) and make sure the fixed-height pieces (bottom bar, cards with a fixed height) survive that maximum. Do not disable scaling.

**RTL.** Beyond rule 8:
- Icons that show a direction (back, chevrons, arrows) mirror in RTL; icons that do not (search, close, play) never do. Put that knowledge in the icon registry (`SvgEnum`), not at call sites.
- Sliders, segmented controls and switch thumbs animate with `AnimatedPositionedDirectional`.
- Media timelines, a reels action rail and Latin wordmarks are wrapped in an explicit `Directionality(textDirection: TextDirection.ltr)`.
- A font that lacks the RTL script's glyphs falls back to the system font with different metrics: check fixed heights in that locale.
- **Pin it with a test** that pumps the shared widgets under `TextDirection.rtl` and asserts geometry (see `flutter-testing`). Without the pin, physical `left`/`right` returns within weeks.

**Formatting is locale-aware.** Dates through `DateFormat` skeletons (`yMMMd`, `MMMd`), numbers and money through `NumberFormat` with the currency's own decimals; never hand-built month names or fixed patterns.

**A count with a unit is always a plural key.** `'$n ${AppStrings.nights}'` reads "1 Nights" in English and is ungrammatical in Arabic for every `n`. Use a `{count}` key with plural forms (`'listing.nights'.plural(n)`); Arabic has zero / one / two / few / many / other. With easy_localization, check `ignorePluralRules`: its default (`true`) only distinguishes 0 / 1 / 2, so Arabic `few` and `many` are never chosen until it is set to `false` (in the app and in every test harness that builds `EasyLocalization`). `plural()` prints the number with `toString()`, so pass a `NumberFormat` for values that may be `3.0`.

**Copy rules.**
- Data never goes into a translation file: an email, a price, a name is injected through a named placeholder (`'login.testAccount'.tr(namedArgs: {'email': email})`), never written into the JSON.
- Every language file has the same keys and the same placeholders; a test pins this (see `flutter-codegen` §6). A key missing in one language shows the raw key there.
- Translations are read below `MaterialApp`. Above it the assets are not loaded yet: `tr()` warns and `plural()` throws. That is why the app title uses `onGenerateTitle:`, not `title:`.
- Technical strings (analytics events, cache keys, API values, log lines) are never translated.
- Design for longer text: German and Arabic copy often runs 30% longer than English. Buttons and chips wrap or shrink to fit rather than clip; check the longest locale on the smallest screen.

**Measuring text** (`TextPainter`) passes the ambient `textScaler` and `textDirection`, caches the result keyed by its inputs, and calls `dispose()`. A painter built per keystroke that ignores the text scale decides layout wrongly at large text sizes.

---

## 12) Loading, empty, error, and locking the screen

| Situation | UI |
|---|---|
| Page or section loading | Shimmer skeleton shaped like the content (`AppShimmer` + `SkeletonBox`), not a centered spinner |
| Loaded, nothing there | The project's empty state widget with icon, title, optional action |
| Load failed | Error state with a retry action. Not the empty state |
| Background refresh failed | Keep what is shown; do not replace it with an error |
| User-initiated request (submit, upload, delete, sign-in, logout) | App-root blocking loader (`BlockingLoaderCubit.run` from the view mixin). The button stays static: no in-button spinner |
| Inline check while typing (username availability) | Non-blocking indicator beside the field |

- The blocking layer must block the **system back gesture** too (a root `PopScope(canPop: false)` while active), not only touches; otherwise Android back pops the route mid-request and the code after the `await` runs against a dead screen.
- A screen that must not be left mid-operation (payment in progress, upload) carries its own `PopScope` and asks before leaving.
- A form with unsaved input confirms before discarding: an `isDirty` getter on the cubit's form session, `PopScope(canPop: !isDirty)`, and the mixin shows the project's confirm dialog. Every multi-field form, not only the first one written.
- **One error + retry component and one empty-state component**, with optional parts genuinely optional (`subtitle: null` renders nothing; passing `''` leaves a blank line and an off-centre block). Feature code never re-assembles "Text + Retry button".
- **One confirm dialog wrapper** with the variants the app needs (destructive / neutral primary, dismissible or not). A copied `Dialog` shell drifts in button style within weeks.
- **The shared sheet wrapper offers a lazy body** (`itemCount` + `itemBuilder`) next to the free-form one. If it always wraps the body in a `SingleChildScrollView`, every list in every sheet (country pickers, likers) is eager.
- Keyboard: dismissal on outside tap is handled once (app root or scaffold); bottom sheets with inputs pad for `viewInsets`.
- Status bar icon colour is set through the project's region widget per screen, not by ad-hoc `SystemChrome` calls.

---

## 13) When You Receive a UI Mockup — The Mentality

This is THE workflow when the user provides a Figma screenshot, screenshot, or design image:

1. **Read the design top-to-bottom**, identify: AppBar / sticky elements / scroll region / sticky footer.
2. **List every visual token** in the design: colors (hex), text styles (size/weight/line-height/color), spacings (px), radii (px), icons, shadows.
3. **Map each token to the project's constants**:
   - Hex color → search `AppColors`. If missing → ADD to `AppColors` first.
   - Text style → search the project's styles (`AppTextStyle` roles here). If missing → add it there (to BOTH `light` and `dark` in a dual-theme `AppTextStyles` extension).
   - Gap between siblings → `Gap(AppSizes.x)`; padding → `AppPaddingSize.x`.
   - Radius → `AppBorderType.x.circular` (`.top` / `.bottom` for partial rounding).
   - Icon → search `SvgEnum`. If missing → add SVG asset + enum case.
4. **Decide widget reuse**: Does an existing widget in `lib/app/common/widgets/` solve this section? Use it. Don't reinvent.
5. **Build the widget tree** outside-in: `AppScaffold` (or `Scaffold`) → header → body sections → bottom area. Extract any visual block that repeats or has independent state into its own widget file.
6. **Wire state** using the project's state manager (Cubit / Riverpod / …) — do not invent a new approach.
7. **Self-check against the checklist below.**
8. **Run static analysis** (`dart analyze` / `flutter analyze`) and fix every warning before declaring done.

### Code-generation order
1. Constants first — add any missing colors, text styles, sizes, strings, SVG enum cases.
2. Widget file(s) — top-down from the screen widget.
3. Wire into router / navigation.
4. Verify in light AND dark mode if both are supported.

---

## 🧱 View construction — the owner's hard rules

A route-level `*View` must read **top-to-bottom as one flat pass**: when you scan `build`, you should see every component of the design in the order it appears on screen. This is a strong, repeatedly-stated owner preference. Concretely:

1. **No separate `*Screen` widget alongside a `*View`.** If a `DiscoverView` exists, do NOT add a private `_DiscoverScreen`/`_Body` that the view just instantiates with a wall of params. The view IS the screen — put the tree in `build`.
2. **No private widget classes** (`class _Foo extends StatelessWidget`) in the view file. A single-use chunk is written inline in the tree (wrap in a `Builder` if it needs a different `BuildContext`). A *meaningful, repeated, or structural* component is promoted to a **public** widget in its own file (atomic-design: atom → molecule → organism), NOT a private class. So the choices are: **inline in the tree** OR **public widget file** — never a private widget class. (Tolerated in a feature: a single `_XSheetBody` inside a sheet file. A `common/widgets/` file may keep private building blocks only it uses.)
3. **No `build*()` extract-methods** (`_buildHeader`, `_buildBody`). The widget tree belongs in `build`, not scattered across helper methods. (Genuine orchestration — show-sheet-then-call-cubit, menu→nav `switch` — is the ONLY thing extracted, and it goes to a `*_view_mixin.dart`, never a method that returns a widget.)
4. **Many params → a model** (or read from the Cubit). A widget taking 8+ loose params (especially data fields) is the smell that signals a missing model. Group the *data* into an Equatable model; behavior callbacks may stay as params (or read the Cubit directly for feature-specific widgets).
5. **Logic homes:** feature/app state + async → Cubit; UI-orchestration (sheets/dialogs/nav/snackbars, needs `BuildContext`) → the feature's single `mixin/<feature>_view_mixin.dart`; transient sheet/form state → draft/session fields on the feature's single Cubit (see clean-arch). Enum label/icon/mapping → getters on the enum's own file. Pure formatters (count/date) → `core/extensions`. Views are `StatelessWidget` — controllers live on the Cubit.
6. **Don't duplicate common widgets.** Search `common/widgets/` first; reuse before building. A widget used by ≥2 features lives in `common/`, never inside one feature.
7. **Atomic, not over-split.** Promote a component when it repeats, owns state, or is a self-contained visual block — not for bare text or a one-line wrapper. A shared "section" widget used by ≥2 callers is justified; splitting a `Text` into its own widget is not.

The litmus test the owner applies: *"When I read the view from top to bottom, can I see every component in the design, in order, without jumping into private classes or helper methods?"* If not, refactor.

---

## ✅ New Widget / New Screen Checklist

Before declaring a widget done:

- [ ] No inline `Color(0xFF…)` / `Colors.xxx` (incl. `Colors.white`/`Colors.black`) — all from `AppColors`.
- [ ] No inline `TextStyle(...)` — from `AppTextStyle.xxx` (this project's static-const styles) or the project's `AppTextStyles`/`TextTheme` if it uses a ThemeExtension.
- [ ] No raw strings for user-facing copy — from `AppStrings` or localization. No mock identity (`'Alex Chen'`) hardcoded in a view — mock data belongs in the Cubit/state/model.
- [ ] Spacing via `Gap(AppSizes.x)` — never `SizedBox(height: N)`.
- [ ] Padding via the extension (`.symmetricPadding`/`.allPadding`/`.onlyPadding`) with `AppPaddingSize`, OR `AppPaddingSize.x.{all,horizontal,vertical}`; `.value` only for mixed sides — never to rebuild a getter by hand. One-sided horizontal padding is `start`/`end`, not `left`/`right`.
- [ ] Radius via `AppBorderType.x.circular` — never `BorderRadius.circular(<number>)` or radius from `AppSizes`.
- [ ] **No laundered magic numbers**: a `static const double _iconSize = 24;` should be `AppSizes.xxLarge`. Off-scale recurring values → extend the scale or share one constant.
- [ ] Icons via `SvgEnum.xxx.svgWidget()` — no inline asset paths.
- [ ] Taps via the project's press wrapper (`AppPressable` here) — no `InkWell` unless ripple is intentional.
- [ ] Responsive: `Expanded` / `Flexible` for fluid content.
- [ ] Factory constructors for visual variants; enum types for color variants.
- [ ] Static `show()` co-located with modal widgets; transient sheet/form state on the feature's single `Cubit` (draft/session fields), NOT a `ChangeNotifier` and NOT a second cubit.
- [ ] Theme verified for what the project actually ships (single light theme here — don't invent `colorChoice`/dark variants it doesn't have).
- [ ] `ThemeData` has an explicit `colorScheme` (+ text selection / progress themes); no per-call `cursorColor` / spinner colour that only repeats the theme.
- [ ] Dual-theme: colour roles from `colorScheme` / `appColors`, not `colorChoice`; every `ThemeExtension.lerp` interpolates its fields.
- [ ] **View is a flat top-to-bottom flow** — no private widget classes, no `build*` extract-methods, no separate `*Screen` widget; every design component is visible in `build`. (See "View construction" above.)
- [ ] **Widget params modest** — group many data params into a model (or read from the Cubit); a widget with 8+ loose params is a smell.
- [ ] Pure formatters (count/date) live in `core/extensions`, not a private `_Formatter` class; enum label/icon/mapping live on the enum.
- [ ] Top-level builder has `buildWhen` / the widget uses `select`; nothing heavy computed in `build`; long lists are lazy and keyed; card images decode at card size.
- [ ] One-sided padding / position / alignment / radius is directional; direction icons mirror; LTR-only parts are wrapped explicitly.
- [ ] Icon-only tap targets have a `semanticLabel`; small controls inside another target set `expandsHitArea: false`.
- [ ] Loading = skeleton, empty = empty state, failure = error + retry; user-initiated requests lock the screen through the blocking loader.
- [ ] A `StatefulWidget` exists only for self-contained machinery and disposes what it creates.
- [ ] **No narrating comments** (a `///` on a shared widget for a contract / reason is fine; Cubit-method comments are the project's separate convention).
- [ ] `dart analyze` clean.

---

## ⛔ Final reminder

This skill describes the MENTALITY. If a project file already implements one of these
patterns under a different name, use THAT name. Do not duplicate. Do not rename.
Do not introduce parallel systems. Read the project first, code second.
