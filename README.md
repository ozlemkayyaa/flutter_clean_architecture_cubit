# App Architecture: Flutter Clean Architecture Template

[🇹🇷 Türkçe](README.tr.md)

This project is a template for starting a new Flutter app. The folder structure, the layers and the basic infrastructure are ready, and one sample flow runs through all of them, so a new project can start on its own features right away.

| Area | Used |
|---|---|
| State management | Cubit (flutter_bloc) |
| Dependency injection | get_it |
| Navigation | auto_route |
| Network | Dio |
| Models and states | freezed |
| Icons, images and fonts | flutter_gen, flutter_svg (SVGs compiled at build time) |
| Localization | gen-l10n (ARB files), intl |
| Lints | very_good_analysis |
| Cache | Hive (hive_ce) |
| Token storage | flutter_secure_storage |
| Theme | Light and dark mode, design tokens |

This README explains how the template works and why it is built this way. The full list of rules is in [`CLAUDE.md`](CLAUDE.md).

The decisions behind the template are also told in an article (in Turkish): [Her Teknik Kararın Bir Nedeni Olmalı: Flutter Clean Architecture](https://ozlemkayaa.medium.com/her-teknik-karar%C4%B1n-bir-nedeni-olmal%C4%B1-flutter-clean-architecture-9e1722058833).

---

## Contents

- [Using it in your project](#using-it-in-your-project)
- [Trying the template](#trying-the-template)
- [Example screens](#example-screens)
- [Folder structure](#folder-structure)
- [How the architecture works](#how-the-architecture-works)
  - [Why the layers are separate](#why-the-layers-are-separate)
  - [One request, from the screen to the server and back](#one-request-from-the-screen-to-the-server-and-back)
  - [Models and states](#models-and-states)
  - [Network and errors](#network-and-errors)
  - [Cache and offline use](#cache-and-offline-use)
  - [Session and tokens](#session-and-tokens)
  - [Screens, navigation and widgets](#screens-navigation-and-widgets)
  - [Theme](#theme)
  - [Localization](#localization)
- [Environment settings](#environment-settings)
- [Code generation](#code-generation)
- [Analyzer rules](#analyzer-rules)
- [Tests](#tests)
- [Adding a feature](#adding-a-feature)

---

## Using it in your project

This section shows, step by step, how to download the template and turn it into your own app. In the examples, the app is called `shop` and the company's domain is `mycompany.com`. Replace them with your own values when you type the commands.

### 1. Requirements

- Flutter must be installed. The template is written and tested with **Flutter 3.50.3** (Dart 3.14.3). Type `flutter --version` in the terminal to see yours.
- Git must be installed.
- The test runner [hottest](https://pub.dev/packages/hottest) must be installed, once per machine: `dart pub global activate hottest`.

### 2. Commands to type in the terminal

Run the commands in order:

```bash
# 1. Go to the folder where you keep your projects
cd ~/projects

# 2. Download the template
git clone https://github.com/ozlemkayyaa/flutter_clean_architecture_cubit.git

# 3. Create your app (use your own values instead of shop and com.mycompany)
flutter create --org com.mycompany --platforms=ios,android shop

# 4. Go into the template folder and download its packages
cd flutter_clean_architecture_cubit
flutter pub get

# 5. Apply the template to your app
dart run tool/apply_template.dart ../shop

# 6. Go into your app's folder and run it
cd ../shop
flutter run --dart-define-from-file=config/development.json
```

When you are done, the folders look like this:

```
projects/
├── flutter_clean_architecture_cubit/   # The template. You don't need to change it; reuse it for your next project.
└── shop/                               # Your app. From now on, you work in this folder.
```

### 3. What do the names in the commands mean?

| In the command | Meaning | Example |
|---|---|---|
| `shop` | Your app's name. It becomes the folder name and the Dart package name. Use only lowercase letters, digits and underscores; no spaces or special characters. It can't start with a digit. | `shop`, `my_shop` |
| `com.mycompany` | Your domain, written backwards. Your app's ID is built from it: `com.mycompany.shop`. The App Store and Google Play identify your app by this ID; if you change it after publishing, the store treats it as a new app. If you don't have a domain, use something like `com.yourname`. | `com.mycompany` |
| `--platforms=ios,android` | The platforms the template prepares (permissions, backup, languages). Another one (`macos`, `web`) can be added later with `flutter create --platforms=<name> .` and needs its own setup. | |
| `../shop` | Your app's folder. `..` means the parent folder. It is written this way because the template and your app sit side by side. | `../my_shop` |

### 4. What does the tool do?

`dart run tool/apply_template.dart ../shop`:

- Copies the template's code, tests, assets, config files and guides (`docs/`) into the `shop` folder.
- Changes the package name in imports to `shop`.
- Names the root widgets after your app: the file `shop_app.dart` and the classes `ShopApp` and `ShopErrorApp`.
- Adds the required packages, assets, fonts and localization settings to `pubspec.yaml`, and replaces `flutter_lints` with `very_good_analysis`.
- Updates the Android settings (adds the internet permission, turns off automatic backup) and lists the app's languages in the iOS `Info.plist`.
- Sets up Git: copies `.gitattributes` and adds the template's rules to `.gitignore`, so personal VS Code settings, `.env` files and Claude's personal files are never pushed.
- Adapts the code to your app's Dart version and regenerates the route, freezed, asset and localization files.

The tool works only on a newly created project. If `lib/` has files other than `main.dart`, it stops, so it never overwrites existing code by accident. If you do want to overwrite, add `--force` to the end of the command.

### 5. What to change for your app

These files are in your app's folder (`shop/`):

| What | File | What to do |
|---|---|---|
| App name inside the app | `lib/app/common/l10n/app_*.arb` | Change `appName` in every language. It appears on the splash screen and in Android's recent apps list. |
| Name under the app icon (Android) | `android/app/src/main/AndroidManifest.xml` | Change `android:label`. |
| Name under the app icon (iOS) | `ios/Runner/Info.plist` | Change `CFBundleDisplayName`. |
| API address | `config/development.json`, `config/production.json` | Set `API_BASE_URL` to your server's address. In the template, `development.json` points at the public demo API JSONPlaceholder and `production.json` is empty (see [Trying the template](#trying-the-template)). While the address is empty, the home screen says "No server address is set yet". |
| Endpoints | `lib/app/common/constants/network_paths.dart` | Add your own endpoints. `examples` belongs to the sample flow and uses the demo API's `/todos` (see the next step). |
| Colors | `lib/app/common/constants/app_colors.dart`, `lib/app/common/theme/app_color_scheme.dart` | Change the palette and the light/dark color schemes to match your design. |
| Font | `assets/fonts/`, `pubspec.yaml` | Replace the Plus Jakarta Sans files and their license (`OFL.txt`; the font's terms require it to ship with the app, and the licenses page in settings shows it), change the family under `fonts:` and run `./scripts/generate.sh`. The theme reads the name from `FontFamily`. |
| Icons and logo | `assets/icons/`, `assets/images/` | Replace the sample SVG icons and `app_logo.png` (with its `2.0x/` and `3.0x/` copies) with your design's files, then run `./scripts/generate.sh`. |
| Text and languages | `lib/app/common/l10n/` | Change the texts in `app_en.arb` and the other languages. For a new language, add `app_<code>.arb` with every key and add the code to `CFBundleLocalizations` in `ios/Runner/Info.plist`. |
| Sign-in and token refresh | `lib/app/common/get_it/service_locator.dart` | Connect your backend's token refresh request to the `refreshTokens` parameter. The steps are in the "Wiring a real backend's auth" section of `CLAUDE.md`. |
| Forced and optional update | (new files) | Before the first release, add a store version gate so an old build can be retired. The template has none; the steps are in the "Adding a store version gate" section of `CLAUDE.md`. |

### 6. Your first feature

The home screen runs one complete sample flow called **Example**: a model, a remote and a local datasource, a repository, the home cubit, and a test for each of them. It carries no sample data; in development it asks the demo API for a list at `/todos`. Nothing has to be deleted before you start:

- For a new screen, copy the Example files under your feature's name and keep the same shape. The steps are in [Adding a feature](#adding-a-feature).
- When your first real list takes the home screen's place, rename the Example classes and files together (for example `ExampleModel` → `ProductModel`, `NetworkPaths.examples` → `NetworkPaths.products`), then run `./scripts/generate.sh`, `flutter analyze` and `hottest`. No other part of the template depends on the Example names.

---

## Trying the template

To run the template as it is, type these in the template folder:

```bash
flutter pub get
flutter run --dart-define-from-file=config/development.json
hottest
```

In development, `API_BASE_URL` points at [JSONPlaceholder](https://jsonplaceholder.typicode.com), a public demo API. It is not ours; it was chosen only to show the Example flow (list, refresh, swipe to delete, offline cache) over a real network. Its data is fake: a delete returns `200` but nothing is removed on the server, so a deleted item comes back when you refresh the list. Change the address and the `NetworkPaths` values when you connect your own backend.

`production.json` is left empty on purpose, so a release build never calls the demo API. While the address is empty, the home screen shows its error state, "No server address is set yet", with a retry button, and nothing is sent over the network. The settings screen works without a server.

---

## Example screens

The template has three small screens. Each one shows a pattern:

| Screen | What it shows |
|---|---|
| **splash** | Plays a short intro while it loads the saved session and sends home's list request in the background, then picks the first screen. |
| **home** | The Example flow: a list fetched from the API (the JSONPlaceholder demo in development) and stored on the device. Without internet it shows the stored list. Pull down to refresh, swipe to delete (after a confirmation). |
| **settings** | Theme and language selection, stored on the device and kept after a restart, and the licenses page. |

---

## Folder structure

```
lib/
├── main.dart                 # Only the main() function
├── core/                     # Infrastructure that doesn't depend on the project
│   ├── auth/                 # Token storage and the interceptor that adds the token
│   ├── cache/                # Cache on top of Hive
│   ├── network/              # Sending requests with Dio
│   ├── network_control/      # Listening to the internet connection
│   ├── result/               # Result and DataResult
│   ├── session/              # Clearing data when the session ends
│   ├── extensions/
│   └── logger/
└── app/                      # App-specific code
    ├── main_app.dart         # Root widget
    ├── main_error_app.dart   # Screen shown if the app fails to start
    ├── common/               # Theme, constants, texts (l10n), shared widgets, router, get_it
    └── features/
        ├── data/             # Models, datasources, repositories
        └── presentation/     # Cubit, view, view mixin and widgets for each screen
```

Modules in `core/` use relative imports, don't depend on `app/` and use no code generation. That is why they can be copied into another project as they are.

`main.dart` only starts the app. The startup steps are in `AppFunctions` and the widget tree is in the root widget, so if a startup step fails, the user sees an error screen instead of a frozen splash.

---

## How the architecture works

### Why the layers are separate

```mermaid
flowchart TD
  View --> Cubit
  Cubit --> Repository
  Repository --> Remote["Remote datasource"]
  Repository --> Local["Local datasource"]
  Remote --> Dio
  Local --> Cache["Hive cache"]
```

Each layer talks only to the layer below it:

| Layer | Job |
|---|---|
| **View** | Draws the screen. Gets its data from the cubit. |
| **Cubit** | Holds the screen's state. Asks the repository for data. |
| **Repository** | Decides where the data comes from: the internet or the cache. |
| **Datasource** | Reaches the internet or the storage on the device. |

The template follows Clean Architecture for a practical reason: each kind of change should land in one place. When the backend renames a field, only the model changes. When the cache moves away from Hive, one file changes. When a screen is redesigned, the cubit and everything below it stay as they are. And because each layer depends on an interface rather than a concrete class, a cubit can be tested with a fake repository, without a device, a server or a database.

Layers cost files, so the template keeps them as thin as each feature allows. A repository always exists, because it is the cubit's only door to data. A datasource exists only when the repository combines sources: Example has a remote and a local datasource because it mixes the network with the cache, while the settings repository talks to the cache directly.

The rules that hold the layers together are checked by `test/architecture/conventions_test.dart`: a view never imports a datasource, the data layer never imports the presentation layer, a cubit never does UI work. A broken rule fails the tests, and CI with them, instead of waiting for a reviewer to notice. How these tests are written, and where they fall short, is told in an article (in Turkish): [Flutter’da Mimari Kuralları Testlerle Korumak](https://ozlemkayaa.medium.com/flutterda-mimari-kurallar%C4%B1-testlerle-korumak-e235ecb4dfb4).

### One request, from the screen to the server and back

The home screen is the reference for every feature. Following its list from start to finish shows each layer's job:

1. **The view opens and asks.** `HomeView` creates `HomeCubit` and calls `load()`. The cubit does nothing in its constructor, so the screen decides when work starts and a test can create a cubit without sending a request.
2. **The cubit asks the repository.** `HomeCubit` shows the cached list at once if there is one (`getCachedExamples()`), otherwise keeps the loader up (`isLoading`), and calls `ExampleRepository.getExamples()`. It numbers each request (`_examplesRequest`), so an older response that arrives late can't overwrite a newer one. After every `await` it checks `isClosed`, so a response that arrives after the screen closed is dropped instead of causing an error.
3. **The repository asks the server.** It calls `ExampleRemoteDatasource`, which sends the request through `INetworkManager`. If splash already sent this request (`prefetchExamples`), the repository returns that response instead of asking again. It doesn't check the connection first: the connection status can say "offline" while the internet works, and an offline request fails within a few seconds anyway.
4. **The network layer answers without throwing.** `DioNetworkManager` returns `NetworkSuccess` or `NetworkFailure`. Each item in the list is parsed by `ExampleModel.fromMap`; a broken item is skipped and the rest are kept.
5. **The repository turns the answer into a result.** A success is written to the cache and returned as `SuccessDataResult`. A failure becomes an `ErrorDataResult` that carries the error code together with the cached list, so the screen can keep showing data. `NetworkResultMapper` does this mapping for every repository.
6. **The cubit writes the state, and the view draws it.** Loading, empty, error and the list each have their own UI. The cubit keeps the error code (`AppErrorCode`) and the view shows its text (`error.message(context.l10n)`), never the backend's message. If cached data came with the error, the list stays on screen with a "showing saved data" note.

A user action follows the same path with one difference. Swiping to delete is handled by the view mixin (`HomeViewMixin.confirmDelete`), which runs the request through `BlockingLoaderCubit.run` and locks the screen until it ends. `HomeCubit.deleteExample` returns `null` on success or the error code on failure, and the mixin shows its text in a snackbar. That way the cubit never touches the UI and can be tested without a screen.

### Models and states

Models (`ExampleModel`, `SettingsModel`) and every cubit state are [freezed](https://pub.dev/packages/freezed) classes. A model or a state needs `==`, `hashCode`, `copyWith` and `toString`, and when these are written by hand they fail silently in two ways. A field forgotten in `props` makes two different states equal, so `emit` drops the new one and the screen doesn't update. And a hand-written `copyWith(error: null)` can't tell "set this to null" from "keep the old value", so clearing an error needs a workaround. freezed generates these members from the field list, so they can't drift from it: `copyWith(error: null)` really clears the field, and the lists in a state can't be changed in place.

freezed is used only for these members. Parsing stays hand-written: `fromMap` reads every field through `ApiValue`, which accepts both `12` and `"12"` for a number and leaves a value it can't read as `null`. A generated `fromJson` (json_serializable) throws on the first unexpected value from the backend and turns a whole list into an error screen, so the template doesn't use it.

`core/` doesn't use freezed. Its few value types (`TokenPair`, `NetworkErrorModel`, `CacheKey`) are written by hand with Equatable, so the folder can be copied into any project without a build step.

### Network and errors

- Requests go through `INetworkManager`. The result comes back as a success (`NetworkSuccess`) or a failure (`NetworkFailure`); nothing is thrown, so a forgotten `try/catch` can't crash a screen.
- Lists are read item by item. A broken item is skipped, and the rest of the list is shown.
- Values from the server are read flexibly through `ApiValue`. For example, `12` and `"12"` are treated as the same number.
- Only GET and HEAD requests are retried, and only on temporary errors: connection errors, 502, 503 and 504. Retrying a POST could create the same order twice, and retrying a timeout would add another full timeout to the wait.
- The user never sees the backend's message. It may be technical, in another language, or reveal details about the server. The app shows its own text for the error code (`AppErrorCode` → its text in the ARB files), so all user-facing text stays in one place, in every language.
- When `API_BASE_URL` is empty, `DioNetworkManager` stops before sending and returns `NetworkErrorCodes.noBaseUrl`. The user sees "No server address is set yet" instead of a vague error.

### Cache and offline use

- The cache runs on Hive, through the maintained `hive_ce` package. Its job here is small: keep lists and settings on the device under a key. The app never uses Hive directly; it goes through `ICacheManager`, and only one file imports Hive, so replacing it changes that file.
- Models are stored as plain maps with their own `toMap` and `fromMap`. No Hive adapters, type IDs or extra code generation are needed, and a stored map that no longer fits the model is read as `null` instead of crashing the app.
- `ExampleRepository` writes every successful response to the cache. The screen opens with the cached list right away and replaces it when the response arrives, so nobody waits on a slow connection to see data they already have. If there is no internet or the request fails, the cached list stays, with a "showing saved data" note.
- When the internet comes back, the list refreshes by itself. While offline, a warning (`MaterialBanner`) is shown at the top of the screen.
- Tokens are never stored in Hive; see the next section.

### Session and tokens

The template has no sign-in screen, but the infrastructure for one is ready:

- Tokens are stored only in the Keychain (iOS) and the Keystore (Android) (`SecureTokenStorage`). Hive is a plain file on the device, so it never holds tokens. A stored value that is corrupt is deleted and the user counts as signed out; when the Keychain itself can't be read (the device is still locked), nothing is deleted and the next read tries again.
- On iOS the Keychain is not deleted with the app, so a reinstalled app would find the old session. On the first launch after an install, `AuthRepository` clears it: Hive is deleted with the app, and an install marker written to it tells the first launch from later ones.
- `AuthInterceptor` adds the token to every request. If the server returns 401, it refreshes the token and sends the request again. If several requests get 401 at the same time, the token is refreshed only once.
- If the refresh is rejected, the session ends. If the internet fails during the refresh, the session is kept: a weak connection shouldn't sign the user out.
- Classes that hold user data implement `Resettable`. When the session ends, `SessionManager` clears them all. `ExampleRepository` is one of them: it clears its cached list, so the next user never sees the previous user's data.

The steps for connecting a real backend are in the "Wiring a real backend's auth" section of `CLAUDE.md`.

### Screens, navigation and widgets

- Cubits that live as long as the app (settings, connection status) are registered in get_it as singletons, and the root widget provides them with `BlocProvider.value`. Cubits that belong to one screen (home, splash) are registered as factories; the screen creates them with `BlocProvider(create:)`, and they close with the screen. Mixing these up breaks things quietly: a singleton provided with `BlocProvider(create:)` is closed when its screen closes and fails the next time the screen opens.
- get_it keeps every dependency in one place (`ServiceLocator`), registered in a fixed order: datasources, then repositories, then cubits. A test replaces any of them with a fake in one line.
- A view's `build` method shows the screen's parts from top to bottom, in order. There are no private widget classes and no `_buildX()` methods: a meaningful part becomes a public widget in `widgets/`, where it can be found, reused and tested on its own.
- Work that needs a `BuildContext`, such as navigation, snackbars and locking the screen, is done in the feature's view mixin (`mixin/<feature>_view_mixin.dart`), not in the cubit.
- Loading, empty and error states each have their own UI. Shared widgets: `AppScaffold`, `AppLoader`, `AppEmptyState`, `AppIcon`, `AppSnackBar`.
- Navigation uses auto_route. Each screen is marked with `@RoutePage()` and added to `AppRouter`, and the generated route classes take the screen's arguments with their types, so a missing argument is a compile error instead of a crash.
- Only splash decides which screen opens first, and only one place (`AppFunctions`) reacts when the session ends: it clears the data and sends the user back to splash. No screen routes to sign-in on its own.
- While a request started by the user is running, the screen is locked and the Android back button and back gesture do nothing, so the same action can't be sent twice.

### Theme

- Colors are first defined in the `AppColors` palette. `ColorScheme` then gives them roles (primary, surface, and so on).
- Material widgets come from the `material_ui` package (`package:material_ui/material_ui.dart`). Flutter 3.50 deprecated `package:flutter/material.dart`, and `flutter analyze` reports every use of it.
- Widgets get colors from `context.colorScheme` and text styles from `context.textTheme`.
- Text follows the system text size up to 1.3× (`MainApp`); raise the cap only after checking every screen at the larger size.
- Icons, images and fonts are reached through the classes flutter_gen writes from `assets/` and `pubspec.yaml` (`Assets.icons.settings`, `Assets.images.appLogo`, `FontFamily.plusJakartaSans`), so a missing or renamed file is a compile error instead of a blank icon at runtime. Icons are SVGs drawn with `AppIcon`, which takes its size and color from `IconTheme` the way `Icon` does. The SVGs are compiled to a binary format when the app is built (`vector_graphics_compiler`), so the app never parses SVG XML while drawing.
- The light and dark themes are built by the same function, so they can't drift apart. The only difference is the color scheme.
- Use `Gap(AppSizes.x)` for spacing, `AppPadding` for padding and `AppRadius` for corner radius. No raw numbers or color codes in widgets, so a design change is made in one place.

### Localization

- The texts are in ARB files (`lib/app/common/l10n/app_en.arb`, `app_tr.arb`), and Flutter's own generator (gen-l10n) turns them into the `AppLocalizations` class. Widgets read `context.l10n.homeTitle`; a key that doesn't exist is a compile error, not a raw key on the screen.
- A text with a value becomes a method with typed parameters, and a count uses each language's own plural rules. No text is loaded at runtime and nothing is kept in a global, so tests get the texts with `lookupAppLocalizations(const Locale('en'))` and need no setup.
- The app follows the device language until the user picks one in settings; the choice is stored like the theme.
- `conventions_test.dart` checks that every language has the same keys and placeholders as English and that every key is used.

---

## Environment settings

```bash
flutter run --dart-define-from-file=config/development.json
flutter run --dart-define-from-file=config/production.json
```

- Settings are in the JSON files in `config/`, and they are added to the app at build time. No setup step runs when the app opens.
- Without the flag, `API_BASE_URL` is empty; the demo API comes only with `config/development.json`.
- These files are committed and can be read from inside the app. Never put secrets such as API keys in them.

---

## Code generation

Four generators run in this project: auto_route for the route classes, freezed for models and states, flutter_gen for assets and fonts, and gen-l10n for the texts in the ARB files.

```bash
./scripts/generate.sh            # generates once
./scripts/generate.sh --watch    # regenerates on every save
```

- Run it after changing a view's `@RoutePage()`, the router, a model, a state, a file in `assets/` or an ARB file.
- The generated files (`app_router.gr.dart`, the `*.freezed.dart` files and `lib/app/common/gen/` with the asset, font and localization classes) are committed, so a fresh clone builds without running the generator first, and a review shows what changed. CI generates them again and fails if anything differs.
- `build.yaml` limits each generator to the files it reads, so builds stay quick as the project grows.
- Every flutter_gen option is written out in `pubspec.yaml` with its value and what it does (Lottie and Rive support, image sizes, the naming style and more), so you can see what can be turned on.
- Never edit a generated file. Change its source and generate again.

---

## Analyzer rules

The rules come from [very_good_analysis](https://pub.dev/packages/very_good_analysis), a strict set of about 220 rules, and `flutter analyze` must report nothing; CI runs it on every pull request and every push to `main`. Among them:

- **Strict types** (`strict-casts`, `strict-inference`, `strict-raw-types`). Reading JSON is where a Flutter app most often fails at runtime: a `dynamic` value silently treated as an `int`. With strict casts every such cast has to be written out, which is why wire data goes through `ApiValue`.
- **Errors that hide** (`unawaited_futures`, `only_throw_errors`, `avoid_dynamic_calls` and others). A forgotten `await` or a method call on `dynamic` compiles fine and fails later, on a user's phone.
- **Resources** (`cancel_subscriptions`, `close_sinks`). A stream left open keeps a closed screen's cubit in memory.
- **Immutability** (`prefer_final_*`, `prefer_const_*`). States and models never change in place, and `const` widgets are not rebuilt.
- **Readability** (`prefer_single_quotes`, `directives_ordering` and others). One style everywhere, so a diff shows only real changes.

- **Imports.** `lib/app/` uses package imports; `lib/core/` uses relative imports (`lib/core/analysis_options.yaml`), so it can be copied into another project.

`analysis_options.yaml` turns off only the rules this template does differently, each with its reason next to it; add a reason before turning another one off. Rules a lint can't express, such as which layer may import which, are in `conventions_test.dart`.

---

## Tests

```bash
hottest
```

- Tests run with [hottest](https://pub.dev/packages/hottest) instead of `flutter test`: it compiles only what changed and runs the files in warm workers, so each test file undoes the global state it changes.
- No mocking library. Fake classes are written by hand in `test/support/` and shared by all tests. A fake behaves like the real class (the fake local datasource really keeps what was saved), so tests check results instead of call sequences.
- Each layer of the Example flow has its own test: model parsing (`example_model_test.dart`), the repository through fake datasources (`example_repository_test.dart`) and the cubit (`home_cubit_test.dart`).
- For each cubit, the tests check that: the constructor sends no request, loading succeeds and fails correctly, an action returns its error, a late, older response doesn't overwrite newer data, and a closed cubit ignores responses.
- `app_flow_test.dart` tests the splash → home → settings flow, deleting and switching the language, on the real root widget and router.
- Expected texts come from `test/support/l10n.dart`, never a literal, so changing a translation never breaks a test.
- `conventions_test.dart` checks the architecture rules, including that models and states are freezed classes and that every language has every key.

---

## Adding a feature

Copy the shape of the Example flow:

1. Write the model in `data/models/` as a freezed class, with `fromMap` reading through `ApiValue` and a written-out `toMap` (like `example_model.dart`).
2. Write the repository in `data/repositories/`. Add datasources only if it combines several sources.
3. Create the cubit (with its freezed state), view, view mixin and widgets in `presentation/<feature>/`. Mark the view with `@RoutePage()`. Put its texts into every ARB file.
4. Register the classes in `ServiceLocator`. Use `registerFactory` for a screen's cubit.
5. Add the route to `AppRouter` and run `./scripts/generate.sh`.
6. Write the tests (model, repository, cubit) and add the feature's fakes to `test/support/`. Then run `flutter analyze` and `hottest`.
