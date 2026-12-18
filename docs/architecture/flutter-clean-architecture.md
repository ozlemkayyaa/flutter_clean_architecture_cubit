---
name: flutter-clean-architecture
description: >-
  Reusable Flutter Clean Architecture mentality for the data layer, state
  management, and dependency injection. Teaches the Result pattern (DataResult),
  Repository (interface + impl), Datasource (remote/local with ApiResponseModel),
  Service (Firebase/external), Model (Equatable + toMap/fromMap/copyWith/props),
  Cubit + State (part directive, immutable state), Enum (value + fromValue), and
  ServiceLocator (get_it) with strict setup ordering. Use when creating a new
  feature, adding a Cubit/Repository/Service/Model/Datasource, wiring dependency
  injection, or when a UI screen needs to be connected to a backend / Firestore /
  external API. Also covers async safety in cubits (stale responses, closed
  cubits, session reset of app-lifetime singletons), cross-screen change
  propagation through repository streams, and the rules for the shared HTTP
  client. Companion to `flutter-widget-architecture`, `flutter-api-integration`
  (binding to a real backend), `flutter-lifecycle-safety` (leaks and races) and
  `flutter-testing`.
---

# Flutter Clean Architecture — Reusable Skill

A project-agnostic blueprint for the **non-UI** half of a Flutter project:
data layer, state management, dependency injection. Pairs with
`flutter-widget-architecture` (UI/theme/widget patterns). Read both before building
a new feature.

---

## 🔴 NON-NEGOTIABLE RULES (read first)

1. **Comments say only what the code cannot.** No comment that narrates the code, no section dividers, no file headers. Follow the project's documented comment policy; the reference project's is: (a) every Cubit method (private ones included) carries ONE short line in the project's language (Turkish), e.g. `// Taslağı gönderir, input'u temizler ve listeyi en alta kaydırır.`; (b) a `///` on a model, enum, datasource, service or shared widget is allowed for the **backend contract** or the **reason behind a choice** (why a field is read as text, why a default exists, which endpoint quirk it absorbs); (c) views and view mixins normally carry none. Check existing files before assuming.
2. **NEVER short-circuit the layer separation.** UI talks to Cubit. Cubit talks to Repository or Service. Repository talks to Datasource. Datasource talks to network/storage. UI does NOT call Datasource. Cubit does NOT call Firebase directly.
3. **NEVER mutate state objects.** Always `emit(state.copyWith(...))`. State must be `Equatable` and immutable.
4. **NEVER throw exceptions across layer boundaries.** Repositories return `DataResult<T>`. Datasources return `ApiResponseModel<T>`. Cubits handle the failure branch explicitly.
5. **NEVER skip ServiceLocator registration.** Every Cubit, Repository, Service, and Datasource is registered in the project's get_it file (`common/get_it/get_it.dart` here) in the prescribed order.
6. **Discovery before creation.** Before adding a new helper class (Result, ApiResponseModel, DioApiManager, the snackbar helper, etc.), search the project for an existing equivalent and use that name.
7. **A Cubit never touches `BuildContext`.** No snackbar, dialog, navigation or sheet call from a Cubit. The Cubit emits state or returns a one-shot result; the view mixin turns that into UI.
8. **Every `await` in a Cubit is a point where the world may have changed.** After it: the cubit may be closed, a newer request may have superseded this one, the user may have logged out. Guard accordingly (see "Async safety" in §7).
9. **Never add a mock to keep a screen alive, and never leave a retired one behind.** When a cubit moves onto its real repository, its mock datasource, mock repository, models only they used, their registrations and tests are deleted in the same change.

---

## 🧭 Step 0 — Project Discovery

The project's `CLAUDE.md` and its real files outrank this document — where they disagree with a snippet here, follow the project and mention the mismatch.

When entering a project, locate these conventions first:

```
lib/
├── app/
│   ├── common/
│   │   ├── get_it/
│   │   │   └── get_it.dart                 → ServiceLocator.setup() + setup order
│   │   ├── router/
│   │   │   └── app_router.dart             → registered first in setup()
│   │   └── widgets/                        → flutter-widget-architecture skill
│   │
│   └── features/
│       ├── presentation/
│       │   └── <feature>/                  → may sit under a panel folder (user/, creator/)
│       │       ├── cubit/
│       │       │   ├── <feature>_cubit.dart
│       │       │   └── <feature>_state.dart  (part of cubit)
│       │       ├── enum/                     → every enum of the feature
│       │       ├── mixin/
│       │       │   └── <feature>_view_mixin.dart
│       │       ├── model/                    → presentation models
│       │       ├── view/
│       │       │   └── <feature>_view.dart
│       │       └── widgets/
│       │
│       └── data/
│           ├── datasources/
│           │   ├── remote/                   → API calls via DioApiManager
│           │   └── local/                    → Hive / shared_prefs / storage
│           ├── enums/
│           │   └── api_<name>.dart           → serializing enums (value + fromValue)
│           ├── models/
│           │   └── <name>_model.dart         → Equatable + toMap/fromMap/copyWith
│           ├── repositories/
│           │   └── <name>_repository.dart    → interface + impl in one file
│           └── services/
│               └── <name>_service.dart       → external SDKs
│
└── core/
    ├── dio_manager/                          → DioApiManager + interceptors
    ├── result/                               → DataResult / Result + helpers
    └── ...                                   → extensions, helpers, logger
```

Locate these reusable helpers by name (they may exist under slightly different names):

- `DataResult<T>` / `SuccessDataResult<T>` / `ErrorDataResult<T>` → Result pattern
- `Result` / `SuccessResult` / `ErrorResult` → void variant of Result
- `ApiResponseModel<T>` → datasource return type with `isSuccess`, `data`, `error`
- `DioApiManager` → wrapper around Dio with base URL, interceptors, converter callback
- the snackbar helper (`AppTopSnackbar.show(context, message:, isError:)` here) → called from the view mixin, never from a Cubit
- `ServiceLocator` / `getIt` → get_it instance + setup methods

If any of these is missing → add it to `core/` first, then use it.

---

## 1) Result Pattern

All cross-layer return values follow a Result pattern instead of throwing.

### Shape

`Result` is the base (actions that carry no data); `DataResult<T>` extends it. Both are `sealed`, the concrete classes `final`:

```dart
sealed class Result {
  const Result(this.success, this.message, {this.errorCode});
  final bool success;
  final String? message;
  final String? errorCode;
}

final class SuccessResult extends Result {
  const SuccessResult({String? message}) : super(true, message);
}

final class ErrorResult extends Result {
  const ErrorResult({required String message, super.errorCode}) : super(false, message);
}

sealed class DataResult<T> extends Result {
  const DataResult(super.success, super.message, this.data, {super.errorCode});
  final T? data;
}

final class SuccessDataResult<T> extends DataResult<T> {
  const SuccessDataResult({required T data, String? message}) : super(true, message, data);
}

final class ErrorDataResult<T> extends DataResult<T> {
  const ErrorDataResult({required String message, super.errorCode}) : super(false, message, null);
}
```

`errorCode` carries the backend's machine-readable code (e.g. `VERIFICATION_CODE_EXPIRED`); the UI maps it to a localized string. Read `result.data` into a local and null-check it instead of `result.data!`.

### Usage rule
- **Datasource** returns `ApiResponseModel<T>` (raw transport result).
- **Repository / Service** returns `DataResult<T>` or `Result` (domain result).
- **Cubit** consumes `DataResult<T>` and `emit`s the appropriate state.

Never let an exception leak from a Repository or Service.

---

## 2) Model Pattern

Every domain model is an immutable `Equatable` class with these five guarantees (a project that adopted freezed gets the same guarantees generated: `flutter-codegen`):

```dart
import 'package:equatable/equatable.dart';

class CreationModel extends Equatable {
  final String? id;
  final CreationType? type;
  final DateTime? createdAt;

  const CreationModel({this.id, this.type, this.createdAt});

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type?.value,
        'createdAt': createdAt?.toIso8601String(),
      };

  factory CreationModel.fromMap(Map<String, dynamic> map) => CreationModel(
        id: map['id'] as String?,
        type: CreationType.fromValue(map['type'] as String?),
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? ''),
      );

  CreationModel copyWith({String? id, CreationType? type, DateTime? createdAt}) =>
      CreationModel(
        id: id ?? this.id,
        type: type ?? this.type,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  List<Object?> get props => [id, type, createdAt];
}
```

### Rules
- File name: `<name>_model.dart`. Class name: `<Name>Model`.
- Fields are `final`. Nullables when the source can omit them.
- Enum fields serialize via `.value` and deserialize via `<Enum>.fromValue(...)`.
- Numbers from JSON go through `num`: `(map['id'] as num).toInt()`. Dates follow the backend's wire format (ISO-8601 strings here); a Firestore project uses `Timestamp` instead.
- `copyWith` covers every field — never partial.
- `props` lists **every** field. A field missing from `props` is a silent bug: two states that differ only in that field compare equal, `emit` is dropped, the screen does not update. When adding a field, add it to the constructor, `copyWith` and `props` in the same edit.
- No `Map` field on a model or state — a named-field class instead.
- Collections in a model or state are never mutated in place (`state.items.add(x)` changes the old state too, so the new one compares equal). Build a new list.

### Reading the wire defensively

`fromMap` on a response is the app's border control. The snippet above uses the simplest casts; a model that parses a real backend goes through the project's tolerant readers (`ApiValue` in the reference project):

```dart
id: ApiValue.requiredInt(map, 'id', BoardModel),            // num or numeric text; reports once if absent
count: ApiValue.intOf(map['count']),                         // nullable stays nullable
createdAt: DateTime.tryParse(map['createdAt'] as String? ?? ''),
items: ApiValue.listOf(map['items'], BoardItemModel.fromMap), // one bad item skipped + reported
```

- No bare `as int` / `as String` / `as Map` / `DateTime.parse` on wire data: one unexpected `null` turns a whole page into "Unexpected error".
- A list parses item by item; a malformed element is skipped and reported once per type.
- A missing amount or count stays `null`; `?? 0` on money reads as "free".
- Date-only fields are built and read as calendar days (never through `toUtc()`); instants are UTC on the wire and `toLocal()` at display.

Full rules: `flutter-api-integration`.

### Nullable `copyWith` — the sentinel pattern

Plain `field: field ?? this.field` can NEVER set a field back to `null` (passing `null` is indistinguishable from "not provided"). When a nullable field must be clearable (a selected date range, an optional filter, an error message), use the sentinel pattern this project uses in its best features (`HotelsState`, `DiscoverState`):

```dart
class HotelFilter extends Equatable {
  final int? starRating;
  const HotelFilter({this.starRating});

  static const Object _sentinel = Object();

  HotelFilter copyWith({Object? starRating = _sentinel}) => HotelFilter(
        starRating: identical(starRating, _sentinel) ? this.starRating : starRating as int?,
      );

  @override
  List<Object?> get props => [starRating];
}
```

For a State field that is *always* reset (like `errorMessage`), the simpler `errorMessage: errorMessage` pass-through (no `??`) is also acceptable — but prefer the sentinel when a field is sometimes kept and sometimes cleared.

---

## 3) Enum Pattern

```dart
enum CreationType {
  text('text', 'A short text creation'),
  image('image', 'An AI-generated image'),
  audio('audio', 'A voice recording');

  const CreationType(this.value, this.prompt);
  final String value;
  final String prompt;

  static CreationType? fromValue(String? value) {
    for (final item in CreationType.values) {
      if (item.value == value) return item;
    }
    return null;
  }
}
```

### Rules
- Place common (cross-feature) enums in `lib/app/common/enum[s]/`. A **presentation feature keeps ALL its enums in its single `lib/app/features/presentation/<feature>/enum/` folder** — UI enums (tab/mode/action) AND filter/option enums attached to a presentation model both live there. Do **NOT** create a `presentation/<feature>/model/enums/` subfolder. Enums that actually serialize (`value`/`fromValue`, used in `toMap`/`fromMap`) belong to the **data layer** (`lib/app/features/data/enums/api_<name>.dart` here).
- Every serializing enum exposes a `value` (serialization key) and, when useful, a `prompt` / `label` / `assetPath`.
- `fromValue` never throws and never maps an unknown value onto a real case: it returns `null`, and the model decides the default. A silent `orElse: () => SomeCase` hides a new backend value behind a wrong one.
- **Presentation getters (`.label`, `.icon`, `.color`, `.title`) live in the enum's OWN file** — either as members of the `enum` or as an `extension` in the same file. A `.label` typically switches over the cases and returns `AppStrings` keys (i18n-friendly). **Do NOT split a bare one-line enum from a separate `_ui.dart` / `_extension.dart` widget file** — that is an anti-pattern (it scatters one concept across two files and the `_ui` suffix is off-convention). Keep the enum and its presentation extension together:

```dart
enum InboxShortcut { newFollowers, activity }

extension InboxShortcutX on InboxShortcut {
  SvgEnum get icon => switch (this) {
        InboxShortcut.newFollowers => SvgEnum.icnUsers,
        InboxShortcut.activity => SvgEnum.icnHeart,
      };
  String get title => switch (this) {
        InboxShortcut.newFollowers => AppStrings.inboxNewFollowersTitle,
        InboxShortcut.activity => AppStrings.inboxActivityTitle,
      };
}
```

---

## 4) Datasource Pattern

Datasources do ONE thing: talk to the wire (network) or to local storage. They return raw `ApiResponseModel<T>`. They do NOT decide UI flow, do NOT throw across layers, do NOT know about Cubit.

### Interface + Implementation

```dart
abstract class AccountRemoteDatasource {
  Future<ApiResponseModel<AccountProfileModel>> fetchMyProfile();
  Future<ApiResponseModel<bool>> updateVisibility({required bool isPrivate});
}

class AccountRemoteDatasourceImpl implements AccountRemoteDatasource {
  AccountRemoteDatasourceImpl({required DioApiManager apiManager})
      : _apiManager = apiManager;

  final DioApiManager _apiManager;

  @override
  Future<ApiResponseModel<AccountProfileModel>> fetchMyProfile() =>
      _apiManager.get<AccountProfileModel>(
        UserApi.account.profile,
        converter: (data) => AccountProfileModel.fromMap(ApiEnvelope.objectOf(data)),
      );

  @override
  Future<ApiResponseModel<bool>> updateVisibility({required bool isPrivate}) =>
      _apiManager.patch<bool>(
        UserApi.account.visibility,
        data: {'isPrivate': isPrivate},
        converter: (data) => ApiEnvelope.fieldOf<bool>(data, 'isPrivate'),
      );
}
```

### Rules
- Always pair an `XRemoteDatasource` abstract class with an `XRemoteDatasourceImpl`.
- `DioApiManager` is **injected through the constructor** — a datasource never builds its own (`DioApiManager(baseUrl: ...)` inline makes it untestable and bypasses the shared interceptors).
- Endpoint paths come from the project's path constants (`UserApi.account.profile` here), not string literals in the datasource.
- Network call delegates to `DioApiManager` with a `converter` callback that maps raw JSON to a typed model.
- Local datasources mirror the same shape but talk to Hive / shared_preferences / file system.
- Datasources do NOT depend on each other. If two datasources need to be combined, that orchestration belongs in a Repository or Service.
- The response envelope is unwrapped by one shared helper (`ApiEnvelope.objectOf/listOf/fieldOf`), and paged bodies by one model per paging style (`PaginatedModel.fromEnvelope`, a cursor page model) — not re-implemented per datasource.
- A datasource never grows a cache, a retry loop or a timeout of its own: those are the HTTP client's job (below).

### The shared HTTP client

One client wrapper (`DioApiManager`) for the app's backend; a second, separately configured instance only for a genuinely different host (a maps or places API), with its own timeouts and logging. Its interceptors carry the cross-cutting rules, so check them before adding behaviour anywhere else:

- **Auth**: token attached per request; on 401 a **single-flight** refresh (concurrent 401s wait on one refresh, then replay); a refresh rejection that means "session is gone" logs out once; a network failure during refresh is not a logout. The error path of the interceptor is wrapped so the handler is always completed: an exception there leaves every waiting request hanging.
- **Per-request headers** (an idempotency key, a one-off locale) go through that call's `Options(headers:)`. Never write them into the shared client's base headers: on an app-wide client, two concurrent requests see each other's values.
- **Retry**: only idempotent reads (GET/HEAD) and only on transient failures (connection error, 502/503/504), with exponential backoff and jitter and a small cap. Never auto-retry a write.
- **Replay and multipart**: `FormData` cannot be sent twice. Anything that replays a request (retry, post-refresh replay) rebuilds the body from its source.
- **Timeouts**: connect/receive in tens of seconds; upload send-timeout scales with body size; uploads report progress.
- **Cache**: opt-in per call with an explicit lifetime (`get(..., cacheFor: Duration(minutes: 10))`), bounded, cleared on write to the same resource and on logout / account switch. Never a blanket "cache every GET", and never on feeds or counters.
- **Logging**: verbose logs in debug only; unexpected failures go to the crash reporter as non-fatals through the logger (`AppLogger.report`), without response bodies or personal data.
- **Errors**: the client turns transport failures into `ApiResponseModel` errors with the backend's `errorCode`; "no connection" is detected by exception type, not by matching message text. A network error is logged **once**, where it is mapped; a logging interceptor plus a log in the manager plus a log per retry hop buries the real line.
- **Initialization fails loudly.** A client whose setup error is swallowed answers every request with "not initialized" for the whole session.
- **Shape**: one private `_send(method, …)` that the verb methods delegate to; multipart building and error mapping as separate, pure, testable classes. A 600-line manager with the same null guard pasted into every verb is the anti-pattern.
- **A third-party host** (maps, places) gets its own client without the auth interceptor, but the same contract: timeouts, every exception (not only `DioException`) turned into an error result, path segments encoded.

### Tokens and local storage

Choosing stores, key registries, stored models, logout clearing and tests: `flutter-local-storage`. The rules below are the ones that cause incidents.

- The access/refresh token pair is written and deleted **atomically** (`putAll` / `deleteAll`). A kill between two `put`s leaves a new access token beside a revoked refresh token; a rotating backend reads the next refresh as token theft and closes every session.
- A 2xx from a token-rotating endpoint that cannot be parsed ends the session. Treating it as a transient failure keeps the old, already-revoked refresh token.
- Encrypted storage **fails closed**: if the key cannot be read, delete it, generate a new one and start empty (the user signs in again). A silent fallback to a plaintext box becomes permanent.
- Startup steps that do not need each other (Firebase → crash reporter as one
  chain, storage, localization, `.env`, native media cleanup) run in one
  `Future.wait<void>([...])`; steps that need a result (device id needs the
  storage box) follow it. `Future.wait` without `eagerError` throws only after
  every step settled, so the startup failure is reported with the crash
  reporter already installed. Reports raised *during* the parallel phase (a
  reset storage box) need the logger to hold them until the reporter is
  attached (small capped buffer, flushed on first assignment, dropped when it
  is `null`). Log the init duration so the gain is measured, not assumed.
- Opening storage at startup is wrapped per box: try → delete the box → reopen. A bootstrap failure still reaches `runApp` with an error screen; a throw before `runApp` is a splash that never ends.
- Local caches of serialized models catch `Object` when decoding (a schema change between app versions throws `TypeError`, not `FormatException`) and drop the bad entry.
- Storage handles are registered objects, not mutable top-level globals, so tests do not need the real storage initialized.

---

## 5) Repository Pattern

Repositories are the **domain boundary**. They take primitives in, return `DataResult<T>` out, and hide the datasource detail.

### Interface + Implementation (same file)

```dart
abstract class AiImageRepository {
  Future<DataResult<String>> generateImage({required String prompt});
  Future<Result> save({required String imageUrl});
}

class AiImageRepositoryImpl with ApiResultMapper implements AiImageRepository {
  AiImageRepositoryImpl({required AiImageRemoteDatasource remoteDatasource})
      : _remoteDatasource = remoteDatasource;
  final AiImageRemoteDatasource _remoteDatasource;

  @override
  Future<DataResult<String>> generateImage({required String prompt}) async =>
      toDataResult(
        await _remoteDatasource.generateImage(prompt: prompt),
        'generateImage',
      );

  @override
  Future<Result> save({required String imageUrl}) async =>
      toResult(await _remoteDatasource.save(imageUrl: imageUrl), 'save');
}
```

The response → result translation is written **once**, in a shared mixin (`core/result/api_result_mapper.dart` in the reference project), and every repository takes it with `with`:

```dart
mixin ApiResultMapper {
  @protected
  DataResult<T> toDataResult<T>(ApiResponseModel<T> response, String operation) {
    final data = response.data;
    if (!response.isSuccess || data == null) {
      _logFailure(response, operation);
      return ErrorDataResult<T>(
        message: response.error?.message ?? 'Unknown error',
        errorCode: response.error?.errorCode,
      );
    }
    return SuccessDataResult<T>(data: data);
  }

  @protected
  Result toResult(ApiResponseModel<bool> response, String operation) { /* same, without data */ }
}
```

A private `_toDataResult` pasted into each repository is the anti-pattern this replaces: the reference project had 44 byte-identical copies before the mixin, and their log lines had drifted apart.

### Rules
- Interface and implementation live in the SAME file.
- File: `<name>_repository.dart`. Classes: `<Name>Repository` + `<Name>RepositoryImpl`.
- Constructor injects datasource(s). Field is `final` and prefixed with `_`.
- Every method returns `DataResult<T>` or `Result`.
- Map datasource error → `ErrorDataResult` with a useful message **and the backend `errorCode`**, through the shared mapper; a null payload on a "successful" response is an error, never `response.data!`.
- No `try`/`throw` in a repository whose datasource already returns `ApiResponseModel`. A repository that touches storage, a platform channel or a parser directly DOES catch, and converts to an error result: nothing throws across the boundary.
- **Multi-step and cross-entity logic lives here, not in the cubit**: fetching all pages of a detail, sequencing several PATCHes of one save, resolving an entity from several entry points, "invite many" with its already-invited rule. When two cubits contain the same block, it belongs in a repository method both call.
- **A repository is the place for change streams.** When an action in one screen must update others (follow state, a deleted post, counts), the repository exposes a broadcast stream (`followChanges`, `deletedPosts`) and cubits subscribe. Cubits do not call each other.
- A repository that caches per-user data clears it on logout (it is registered with the session reset, see §8).

---

## 6) Service Pattern

Services wrap Firebase SDKs or other external SDKs that don't fit the abstract-datasource shape (because the SDK already provides its own typed interface). They live in `lib/app/features/data/services/`.

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CreationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _collection => _firestore.collection('creations');

  Future<DataResult<CreationModel>> create({required CreationModel creation}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return const ErrorDataResult<CreationModel>(message: 'Not authenticated');
      }
      final doc = _collection.doc();
      final saved = creation.copyWith(id: doc.id);
      await doc.set(saved.toMap());
      return SuccessDataResult<CreationModel>(data: saved);
    } catch (e) {
      return ErrorDataResult<CreationModel>(message: e.toString());
    }
  }
}
```

### Rules
- Service uses the SDK directly (FirebaseFirestore / FirebaseAuth / FirebaseStorage / etc.).
- ALWAYS wrap calls in `try-catch` and convert the exception to `ErrorDataResult` / `ErrorResult`.
- Check authentication state where the operation requires a signed-in user.
- Return `DataResult<T>` or `Result` — never let `FirebaseException` leak.

---

## 7) Cubit + State Pattern

Each feature has ONE primary Cubit. The State is declared with the `part` directive inside the cubit file.

### State

```dart
part of 'generate_cubit.dart';

class GenerateState extends Equatable {
  final bool isLoading;
  final String? prompt;
  final List<CreationModel> creations;
  final String? errorMessage;

  const GenerateState({
    this.isLoading = false,
    this.prompt,
    this.creations = const [],
    this.errorMessage,
  });

  static const Object _sentinel = Object();

  GenerateState copyWith({
    bool? isLoading,
    String? prompt,
    List<CreationModel>? creations,
    Object? errorMessage = _sentinel,
  }) =>
      GenerateState(
        isLoading: isLoading ?? this.isLoading,
        prompt: prompt ?? this.prompt,
        creations: creations ?? this.creations,
        errorMessage: identical(errorMessage, _sentinel)
            ? this.errorMessage
            : errorMessage as String?,
      );

  @override
  List<Object?> get props => [isLoading, prompt, creations, errorMessage];
}
```

### Cubit

```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

part 'generate_state.dart';

class GenerateCubit extends Cubit<GenerateState> {
  GenerateCubit({
    required AiImageRepository aiImageRepository,
    required CreationService creationService,
  })  : _aiImageRepository = aiImageRepository,
        _creationService = creationService,
        super(const GenerateState());

  final AiImageRepository _aiImageRepository;
  final CreationService _creationService;

  // Prompt alanını günceller.
  void promptChanged(String value) => emit(state.copyWith(prompt: value));

  // Sayfa açılışında kayıtlı üretimleri yükler; hata state'e yazılır.
  Future<void> load() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    final result = await _creationService.fetchAll();
    if (isClosed) return;
    final creations = result.data;
    if (!result.success || creations == null) {
      emit(state.copyWith(isLoading: false, errorMessage: AppStrings.generateLoadError));
      return;
    }
    emit(state.copyWith(isLoading: false, creations: creations));
  }

  // Görseli üretip kaydeder; hatada gösterilecek mesajı, başarıda null döner.
  Future<String?> generate() async {
    final prompt = state.prompt;
    if (prompt == null || prompt.isEmpty) return AppStrings.generateEmptyPrompt;

    final imageResult = await _aiImageRepository.generateImage(prompt: prompt);
    if (!imageResult.success) return imageResult.message ?? AppStrings.generateFailed;

    final saveResult = await _creationService.create(
      creation: const CreationModel(type: CreationType.image),
    );
    final saved = saveResult.data;
    if (!saveResult.success || saved == null) {
      return saveResult.message ?? AppStrings.generateFailed;
    }

    if (!isClosed) emit(state.copyWith(creations: [saved, ...state.creations]));
    return null;
  }
}
```

The two methods show the two failure channels:
- **Page load** (`load`) → failure goes into **state** (`errorMessage`); the view renders a real error/empty state from it.
- **User-initiated action** (`generate`) → the **return value** carries the one-shot outcome (`String?` error, `bool`, or a small result enum). The view mixin awaits it and shows the snackbar. Do NOT add a `*Tick` / `lastError` field to state just so a `BlocListener` can fire once.

### Rules
- `part 'xxx_state.dart';` directive — state is NOT a separate library.
- State extends `Equatable`; every mutation goes through `copyWith` + `emit`.
- State fields are `final`; default values inline (`isLoading = false`).
- Use one combined State class with nullable / optional fields — NOT a sealed class of sub-states (matches existing project style).
- Initial state via `super(const XState())`. **No network request in the constructor** — data is loaded by an explicit `load()` / `beginX()` call.
- Repository / Service injected via constructor; fields are `final` and prefixed with `_`.
- For loading flows: `emit(state.copyWith(isLoading: true))` → call → `if (isClosed) return;` → branch on `result.success`.
- No `BuildContext`, no snackbar/dialog/navigation call, no `.data!` in a Cubit.
- Every Cubit method (public and private) carries the project's one-line comment when the project has that convention (Turkish here).
- One status, one field. Several independent booleans that together encode a single status (`isLoading` + `isSubmitting` + `hasFailed` + `isDone`) admit impossible combinations; use one enum field. Independent concerns keep independent flags.
- A cubit stays ONE cubit as the feature grows; what moves out when it passes ~600 lines is logic, downward: query building → a getter on the state or a factory on the query model; multi-request sequences → the repository; parsing and rules → the model; helpers shared with a sibling cubit → a small plain class in `common/`.

### Async safety

```dart
int _listRequest = 0;

// Listeyi baştan yükler; daha yeni bir istek başladıysa sonucu atar.
Future<void> load() async {
  final request = ++_listRequest;
  emit(state.copyWith(isLoading: true, errorMessage: null));
  final result = await _repository.fetchPage(1);
  if (isClosed || request != _listRequest) return;
  ...
}
```

- **`if (isClosed) return;` after every `await` that is followed by `emit`** in a route-scoped cubit. Emitting on a closed cubit throws.
- **Request token for anything that can be superseded** (search-as-you-type, tab or filter change, pull-to-refresh during paging): bump a counter when starting, compare after the await, drop the stale result.
- **Paging lock**: a "loading more" flag set before the request and cleared on every exit path, success and failure; a refresh invalidates in-flight pages through the same token.
- **Optimistic update → rollback**: emit the new value, and on failure undo **only your own change against the current state** (re-insert the removed item, flip back the one field). Restoring a snapshot taken before the request erases whatever arrived meanwhile. Return the error to the mixin.
- **Tokens are monotonic counters, not "the key I asked for".** Comparing the response's period/tab to the selected one fails for A → B → A: the first A response lands after the second.
- **A superseded request reports "stale", not "success".** A drain or refresh loop that counts a dropped response as done never re-runs, and the newest data waits for the next event.
- **Rapid toggles (privacy switches, follow, like) keep a per-field edit counter**; only the latest edit may apply the server echo or roll back.
- **Paging lives in one helper, not in each cubit.** Page number, has-more, in-flight dedupe, generation guard, dedupe-on-append and re-reading the last page after a delete are the same in every list. Six hand-copied versions drift, and each drift is a bug (one cubit's token, another's missing reset). A small `PagedList<T>` owned as a field keeps each cubit's state fields while sharing the mechanics. Keep it narrow: rows, page and has-more stay in state; the helper owns the generation (`restart()` on first-page load **and** on session reset, `isCurrent(gen)` after every await), a single-flight `next()` whose cleanup checks identity, `loadWhile(condition)` for fill / load-remaining loops, and `appendNew` keyed by a record when ids are unique only per type (`(type, id)`). Declare it `late final` so it can take the cubit's own `_fetchNextPage`. A list with several queues or a windowed refresh (two request types loaded in turn, re-sorted on merge) is not forced into it.
- **App-lifetime (singleton) cubits never close**, so `isClosed` protects nothing. They implement the project's reset contract (`Resettable.resetSession()`), keep a session counter that `resetSession` bumps, null any `_loading ??=` single-flight future there, and compare the counter after awaits so a response for the previous account cannot land in the next one's state.
- **Timers that count** (resend countdown, payment deadline) compute from an end timestamp, not by decrementing each tick: a backgrounded app does not tick.
- Subscriptions, timers, controllers and focus nodes are fields, released in `close()`.

Details and the audit checklist: `flutter-lifecycle-safety`.

### Where does logic go? (Cubit vs View-mixin vs Controller)

This is the decision that prevents fat views and bloated cubits. Three homes:

| Logic kind | Home | Why |
|---|---|---|
| App/feature state, async calls, repository/service access | **Cubit** | Single source of truth, testable, survives rebuilds |
| Sheet/dialog/picker choreography, navigation, snackbar wiring (anything needing `BuildContext`) | **View mixin** on the (Stateless) view | Reusable view-level orchestration that is too `context`-bound for the Cubit and too heavy for `build()` |
| Transient state of a sheet/form/picker that belongs to the feature (filter draft, guest counter, form fields) | **The feature's single `Cubit`** — draft / session fields on its state | One feature = one cubit; see the "Transient UI state" section. Do NOT reach for `ChangeNotifier`/`ValueNotifier`, and do NOT add a second cubit. |

### View orchestration mixin

Extract sheet-launching / navigation / snackbar choreography out of `build()` into a `mixin` mixed onto the view (`class XView extends StatelessWidget with XViewMixin`). Keep `build()` declarative. The file is `<feature>/mixin/<feature>_view_mixin.dart`.

```dart
mixin HotelProfileViewMixin {
  Future<bool> openSaveFlow(BuildContext context, {required HotelPost hotel}) async {
    final target = await HotelSaveSheet.show(context);
    if (target == null) return false;
    return switch (target) {
      HotelSaveTarget.board => _openSaveToBoard(context, hotel: hotel),
      HotelSaveTarget.trip  => _openSaveToTrip(context, hotel: hotel),
    };
  }
}
```

Rule of thumb: if a view has more than ~1 sheet/nav callback, those callbacks belong in a `*_view_mixin.dart`. **ONE mixin per FEATURE, not per view** — a single `<feature>_view_mixin.dart` holds the orchestration for ALL of the feature's views, and each view does `with <Feature>ViewMixin`. Do NOT create a separate mixin per view. Precedents: `InboxViewMixin` (shared by `InboxView`/`InboxActivityView`/`InboxSearchView`), `DiscoverViewMixin` (shared by `DiscoverView` + `ReportPostView`).

### Transient UI state — held in a Cubit (NOT a `ChangeNotifier`)

> **Project rule:** ALL transient UI state lives in a `Cubit`, never a `ChangeNotifier`/`ValueNotifier`. **One cubit per feature — strict.** `<feature>/cubit/` holds ONLY the feature's cubit + state.
> - **An in-feature sheet** (filter/sort/options, a draft edited then applied) → a `draftX` field on the feature state.
> - **A form / detail view that belongs to the feature** (`BoardFormView` inside `boards/`) → a **session field** on the feature state (`BoardsState.formSession`), bracketed by `beginX` / `endX`. It does NOT get its own `XFormCubit`.
> - **A separate feature folder** (`edit_post/`, `trip_detail/`, `post/`) is its own feature and so has its own single cubit — registered with `registerFactory` and provided by a local `BlocProvider` so it disposes with the route.
> - **A shared route-level capability** (comments, save, share, add collaborators) lives under `common/interactions/`, not under any feature.
>
> (The owner: "the feature has one cubit — use it.") `TextEditingController`/`FocusNode`/`ScrollController` live as `final` fields ON the cubit and are disposed in its `close()`. Views stay Stateless.

**In-feature sheet — the reference is Discover's filter sheet.** A `draftX` field on the feature state + draft mutators + an `applyDraftX` commit on the feature cubit; the sheet binds to the SAME cubit (no new one):

```dart
// DiscoverState: final DiscoverFilter filter; final DiscoverFilter draftFilter;
// DiscoverCubit:
void beginFilterEditing() => emit(state.copyWith(draftFilter: state.filter));
void selectDraftSort(DiscoverSortOption s) =>
    emit(state.copyWith(draftFilter: state.draftFilter.copyWith(sort: s)));
void applyDraftFilter() {
  if (state.filter == state.draftFilter) return;
  emit(state.copyWith(filter: state.draftFilter));   // commit draft → applied
}

// Sheet — no new cubit, bound to the SAME feature cubit via bloc:
static Future<void> show(BuildContext context, {required DiscoverCubit cubit}) {
  return AppBottomSheet.show<void>(
    context,
    body: BlocBuilder<DiscoverCubit, DiscoverState>(
      bloc: cubit,
      buildWhen: (p, c) => p.draftFilter != c.draftFilter,
      builder: (_, state) => /* sections read state.draftFilter, call cubit.selectDraft… */,
    ),
    bottomActions: Builder(builder: (ctx) => ElevatedButton(
      onPressed: () { cubit.applyDraftFilter(); ctx.router.maybePop(); }, child: ...)),
  );
}
// View-mixin opens it: cubit.beginFilterEditing(); DiscoverFiltersSheet.show(context, cubit: cubit);
```

**In-feature form / detail view — the reference is the Boards form.** The session is a field on the feature state; the mixin's route opener brackets it — `beginX` BEFORE the push, `endX` AFTER it returns (in a `finally`, so a failed push still clears it):

```dart
// BoardsCubit — the controller is a final field, disposed in close():
final TextEditingController formNameController = TextEditingController();

// Form session'ını başlatır (board null = oluşturma, dolu = düzenleme).
void beginBoardForm({BoardModel? board}) {
  formNameController.text = board?.name ?? '';
  emit(state.copyWith(
    formSession: BoardFormSession(board: board, isPrivate: board?.isPrivate ?? false),
  ));
}

// Form session'ını sıfırlar.
void endBoardForm() => emit(state.copyWith(formSession: const BoardFormSession()));

// BoardsViewMixin — pushSession runs begin → push → end:
Future<void> openBoardForm(BuildContext context, {BoardModel? board}) async {
  final cubit = context.read<BoardsCubit>();
  await context.router.pushSession(
    begin: () => cubit.beginBoardForm(board: board),
    route: BoardFormRoute(board: board),
    end: cubit.endBoardForm,
  );
}
```

`BoardFormView` is Stateless and reads `state.formSession` with a `buildWhen` on that slice. There is no `BoardFormCubit`.

**Separate feature with its own cubit** — `BlocProvider(create: (_) => getIt<PostDetailCubit>())` at the top of the view, the cubit registered with `registerFactory`. Precedents: `PostDetailCubit`, `EditPostCubit`, `TripDetailCubit`, `UserProfileCubit`. Each lives in its OWN feature folder — none is a second cubit inside another feature.

---

## 8) ServiceLocator (get_it) Pattern

A single `ServiceLocator` class registers EVERY injected dependency, in the correct order.

```dart
import 'package:get_it/get_it.dart';

final getIt = GetIt.instance;

final class ServiceLocator {
  ServiceLocator._();

  static final ServiceLocator instance = ServiceLocator._();

  void setup() {
    _setupRouter();
    _setupService();
    _setupDataSource();
    _setupRepository();
    _setupCubit();
  }

  void _setupRouter() {
    getIt.registerLazySingleton<AppRouter>(AppRouter.new);
  }

  void _setupService() {
    getIt.registerLazySingleton<DioApiManager>(
      () => DioApiManager(baseUrl: Config.apiBaseUrl),
    );
    getIt.registerLazySingleton<CreationService>(CreationService.new);
  }

  void _setupDataSource() {
    getIt.registerLazySingleton<AiImageRemoteDatasource>(
      () => AiImageRemoteDatasourceImpl(apiManager: getIt<DioApiManager>()),
    );
  }

  void _setupRepository() {
    getIt.registerLazySingleton<AiImageRepository>(
      () => AiImageRepositoryImpl(
        remoteDatasource: getIt<AiImageRemoteDatasource>(),
      ),
    );
  }

  void _setupCubit() {
    getIt.registerLazySingleton<GenerateCubit>(
      () => GenerateCubit(
        aiImageRepository: getIt<AiImageRepository>(),
        creationService: getIt<CreationService>(),
      ),
    );
    getIt.registerFactory<PostDetailCubit>(
      () => PostDetailCubit(postsRepository: getIt<PostsRepository>()),
    );
  }
}
```

### Setup order — DO NOT CHANGE
```
Router → Services → DataSources → Repositories → Cubits
```

Each layer depends on the previous, so the previous must be registered first.

### Rules
- Services, datasources and repositories → `registerLazySingleton` (constructed on first access).
- **Cubit lifetime follows its scope.** An app-wide cubit provided at the root → `registerLazySingleton`. A route-scoped cubit provided by a local `BlocProvider` → `registerFactory`, so each route gets a fresh instance that `BlocProvider` closes. A singleton cubit behind a local `BlocProvider` gets closed on the first pop and is dead on the second visit.
- Register against the **abstract** type, construct the **impl**: `register<AiImageRepository>(() => AiImageRepositoryImpl(...))`.
- Every dependency arrives through the constructor from `getIt<...>()` inside the factory — including `DioApiManager` for datasources.
- **One DI style for cubits.** Every cubit, scoped ones included, is registered as a factory and resolved as `getIt<XCubit>()`. A view that builds `XCubit(repository: getIt<XRepository>())` itself imports the data layer into the UI and bypasses the registry.

### Dependency direction

`core/` knows nothing of `app/` (configuration and strings are injected or the code lives in `app/`). `data/` knows nothing of `presentation/` (a model or enum both need lives in `data/`). `common/` knows nothing of a feature (what a shared widget needs from a feature arrives as a callback or an interface). A feature imports another feature only for something that should probably be promoted: a module imported by five features is `common/` in disguise, and two features importing each other are one concept split in two. Check with the import graph at each audit and pin the rules with a test (`flutter-testing`).
- Call `ServiceLocator.instance.setup()` ONCE during bootstrap, before `runApp`.
- When the file grows past a few hundred lines, split it by layer (`services_setup.dart`, `datasources_setup.dart`, `repositories_setup.dart`, `cubits_setup.dart`) with `get_it.dart` calling them in order. The order rule does not change.
- Removing a class removes its registration in the same change; a registration nobody resolves is dead code that still constructs on first accidental access.
- `getIt<...>()` is called in the setup files, in `BlocProvider(create:)`, and in view mixins that open a route-scoped capability. Not inside widgets' `build`, not inside models, and not from one cubit to fetch another.

### Session-scoped singletons

Anything app-lifetime that holds per-user data (singleton cubits, managers, repositories with caches) must be emptied on logout and account switch, or the next account sees the previous one's data.

```dart
abstract interface class Resettable {
  void resetSession();
}

class SessionManager {
  SessionManager(this._resolveResettables);
  final List<Resettable> Function() _resolveResettables;

  void resetAll() {
    for (final resettable in _resolveResettables()) {
      resettable.resetSession();
    }
  }
}
```

- The reset list sits in the setup file next to the cubit registrations, so adding a singleton cubit and adding it to the list are one glance apart.
- `resetAll` isolates each participant (`try` per reset, report the failure) and runs shared cleanup in `finally`; one throwing reset must not leave the rest holding the previous account's data.
- A singleton that checks its session counter in `load()` but not in its save / patch / secondary fetch methods is only half protected: every `await` checks it.
- `resetSession` restores the initial state, clears controllers, cancels timers, bumps the session counter and drops in-flight single-flight futures. It does **not** start a load.
- Route-scoped (factory) cubits are not in the list: their `close()` is their cleanup.
- Also cleared at logout: HTTP cache, image disk cache of private media, WebView cookies, push token registration.

### App wiring

`main.dart` only bootstraps and calls `runApp`. The root widget (`app/<app>_app.dart`) provides the app-wide cubits:

```dart
class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<GenerateCubit>(create: (_) => getIt<GenerateCubit>()),
        // …one entry per app-wide Cubit; BlocProvider is lazy by default
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: getIt<AppRouter>().config(),
      ),
    );
  }
}
```

Add `darkTheme:` only if the project actually ships a dark theme.

---

## 9) Error Handling

Errors travel as `ErrorDataResult` / `ErrorResult`. The Cubit decides WHAT failed; the view mixin decides HOW the user sees it.

```dart
// Cubit — returns the message to show, null on success. No snackbar here.
// Board'u siler; başarıda listeden düşer, hatada gösterilecek mesajı döner.
Future<String?> deleteBoard(int id) async {
  final result = await _boardsRepository.deleteBoard(id);
  if (!result.success) return result.message ?? AppStrings.boardsDeleteFailed;
  if (!isClosed) {
    emit(state.copyWith(boards: state.boards.where((b) => b.id != id).toList()));
  }
  return null;
}

// View mixin — locks the screen for the request, then shows the outcome.
Future<void> confirmDelete(BuildContext context, BoardModel board) async {
  final cubit = context.read<BoardsCubit>();
  final error = await context.read<BlockingLoaderCubit>().run(
    () => cubit.deleteBoard(board.id),
  );
  if (!context.mounted) return;
  AppTopSnackbar.show(
    context,
    message: error ?? AppStrings.boardsDeleteSuccess,
    isError: error != null,
  );
}
```

### Rules
- Cubit handles failure FIRST, success SECOND.
- **Page load** failure → `errorMessage` in state → the view renders a real error state. **User-initiated action** failure → returned from the cubit method → the mixin shows the project's snackbar (`AppTopSnackbar` here).
- If the project has an app-root blocking loader (`BlockingLoaderCubit.run` here), user-initiated backend requests (submit / upload / delete / sign-in) go through it from the mixin — no in-button spinner. Page loads use skeletons; inline checks stay non-blocking.
- User-facing error copy comes from the project's strings/localization (`AppStrings`), never an inline literal. Map a backend `errorCode` to a localized string through one catalog (an `ApiErrorCode` enum); for codes without a specific message use a generic localized one. In a localized app the backend's raw `message` is for logs, not for the screen.
- Inside a Service that wraps an SDK, `try-catch` and convert the exception to `ErrorDataResult`. Plugin calls that can stall (sign-in, pickers, media processing) get a timeout.
- NEVER swallow errors silently — a failed load leaves `errorMessage` in state; a failed action returns a non-success result. An empty `catch` at minimum logs; an unexpected one reports to the crash reporter.
- **Failed is not empty.** A failed load renders an error state with retry; the empty state is for a successful, empty answer. A silent background refresh that fails keeps what is on screen and does not overwrite it with an error.
- A partial failure of a multi-step save leaves state matching the server's last known truth (re-read it if unsure) and tells the user; it never leaves the screen showing the pre-save value as if nothing happened.

---

## 10) New Feature Workflow

When asked to add a new feature, execute these steps in order. Skip a step only if the user explicitly says it's not needed.

1. **Scaffold the presentation folder**
   ```
   lib/app/features/presentation/<feature>/
     cubit/<feature>_cubit.dart
     cubit/<feature>_state.dart         (part of cubit)
     enum/                              (if the feature has enums)
     mixin/<feature>_view_mixin.dart
     view/<feature>_view.dart
     widgets/
   ```
2. **Add models** under `lib/app/features/data/models/` and serializing enums under `lib/app/features/data/enums/`.
3. **Add datasource** under `lib/app/features/data/datasources/remote/` (or `local/`), following the project's sub-folders (`user/`, `creator/` here).
4. **Add repository** under `lib/app/features/data/repositories/` (interface + impl in one file).
5. **Add service** under `lib/app/features/data/services/` if the feature wraps an external SDK.
6. **Update `ServiceLocator`**: register service → datasource → repository → cubit (in that order, in the matching `_setup*` method). Singleton for an app-wide cubit, `registerFactory` for a route-scoped one.
7. **Provide the Cubit**: an app-wide cubit goes into the root `MultiBlocProvider` (`app/<app>_app.dart`, not `main.dart`); a route-scoped one gets a local `BlocProvider` at the top of its view.
8. **Add route** to `app_router.dart` if the view is a destination (arguments, launchers, links: `flutter-navigation`).
9. **Build the view** using `flutter-widget-architecture` skill (AppScaffold / theme / widgets).

### Self-check at the end
- All new classes registered in `ServiceLocator`.
- Cubit failure branch handled in EVERY async method.
- Repository returns `DataResult<T>` — no leaked exceptions.
- Datasource returns `ApiResponseModel<T>` — no business logic.
- Model has `Equatable` + `toMap` + `fromMap` + `copyWith` + `props`.
- State uses `part` directive and `copyWith`; nullable-clearable fields use the sentinel pattern.
- View uses theme tokens, no hardcoded colors / sizes / strings.
- Sheet/nav/snackbar choreography lives in the feature's `*_view_mixin.dart`, not in `build()` and not in the Cubit.
- Transient UI state lives in a `Cubit` (controllers disposed in `close()`), never a `ChangeNotifier`/`ValueNotifier`: an in-feature sheet uses draft fields + `applyDraftX`; an in-feature form/detail view uses a session field bracketed by `beginX`/`endX`. One feature = one cubit; only a separate feature folder has its own.
- Enum presentation getters live in the enum's own file (no `_ui.dart` split).
- Comments follow the project's policy: the one-line Cubit-method comments, and a `///` only where a backend contract or a non-obvious reason needs stating.

---

## 11) Folder Structure (recap)

```
lib/
├── app/
│   ├── common/
│   │   ├── constants/         → flutter-widget-architecture skill
│   │   ├── enum[s]/           → cross-feature enums
│   │   ├── get_it/
│   │   │   └── get_it.dart    → ServiceLocator
│   │   ├── interactions/      → shared route-level capabilities (comments, save, share)
│   │   ├── router/
│   │   │   └── app_router.dart
│   │   ├── theme/             → flutter-widget-architecture skill
│   │   └── widgets/           → flutter-widget-architecture skill
│   └── features/
│       ├── data/
│       │   ├── datasources/{remote,local}/
│       │   ├── enums/
│       │   ├── models/
│       │   ├── repositories/
│       │   └── services/
│       └── presentation/
│           └── <feature>/{cubit,enum,mixin,model,view,widgets}/
└── core/
    ├── dio_manager/
    ├── result/
    ├── extensions/
    ├── helpers/
    └── logger/
```

---

## 12) Naming Conventions

| Element | Convention | Example |
|---|---|---|
| Class | `PascalCase` | `GenerateCubit`, `CreationModel` |
| File | `snake_case.dart` | `generate_cubit.dart`, `creation_model.dart` |
| Variable / field | `camelCase` | `isLoading`, `selectedImage` |
| Private field | `_camelCase` | `_repository`, `_apiManager` |
| Constant (static) | `camelCase` static const | `AppStrings.appName` |
| Interface | `<Domain>Repository` / `<Domain>RemoteDatasource` | `AiImageRepository` |
| Implementation | `<Interface>Impl` | `AiImageRepositoryImpl` |
| Model | `<Name>Model` | `CreationModel` |
| Response | `<Name>Model` (or `<Name>ResponseModel` if the project already uses that suffix) | `AccountProfileModel` |
| Enum file (serializing) | follow the project's existing files — `api_<name>.dart` under `data/enums/` here | `api_preferred_language.dart` |
| Cubit | `<Feature>Cubit` | `GenerateCubit` |
| State | `<Feature>State` | `GenerateState` |
| Service | `<Domain>Service` | `CreationService` |

---

## 13) Import Organization

Order:
1. `dart:` SDK imports
2. `package:flutter/` imports
3. Third-party `package:` imports
4. Project imports (`package:<app_name>/...` — match what the project's files already use)

Group with one blank line between groups. Within a group, alphabetical.

---

## ✅ Pre-merge Checklist

- [ ] Cubit + State use `part` directive
- [ ] State is `Equatable` with `copyWith` + `props`
- [ ] Model is `Equatable` with `toMap` + `fromMap` + `copyWith` + `props`
- [ ] Repository has interface + impl in one file; returns `DataResult<T>`
- [ ] Datasource returns `ApiResponseModel<T>`; no business logic
- [ ] Service returns `DataResult<T>` / `Result`; SDK calls wrapped in try-catch
- [ ] ServiceLocator updated in correct order (Router → Services → DataSources → Repositories → Cubits)
- [ ] App-wide Cubit is a singleton provided at the root; route-scoped Cubit is `registerFactory` + local `BlocProvider`
- [ ] Cubit failure branch handled in every async method: load failures in state, action failures returned to the mixin, which shows the snackbar
- [ ] No `BuildContext` / snackbar / navigation in a Cubit; no request in a Cubit constructor
- [ ] Cubit methods carry the project's one-line comment convention (Turkish, in this project)
- [ ] Transient UI state in a `Cubit`, not a `ChangeNotifier`/`ValueNotifier` — in-feature sheets use draft fields, in-feature forms use a `beginX`/`endX` session on the feature's single cubit. One feature = one cubit. Feature enums live in `enum/`, never `part of` a cubit.
- [ ] Sheet/nav/snackbar choreography extracted to the feature's `*_view_mixin.dart`
- [ ] Enum presentation getters (`.label`/`.icon`) live in the enum's own file — no `_ui.dart` split
- [ ] No exceptions leak across layers
- [ ] No inline strings; copy via `AppStrings` or localization; error text from the error code, not the backend message
- [ ] Every state/model field is in the constructor, `copyWith` AND `props`
- [ ] After each `await` before an `emit`: `isClosed` guard; superseded requests dropped by token; singleton cubits guard with a session counter and are in the reset list
- [ ] Repositories use the shared result mapper; no pasted `_toDataResult`
- [ ] Wire parsing is tolerant: no bare casts, per-item list parsing, nullable amounts, date-only fields never through `toUtc()`
- [ ] No new mock; a retired mock left with its registrations and tests
- [ ] Comments follow the project policy (Cubit-method line; `///` only for contract / reason)
- [ ] `dart analyze` clean; tests added per `flutter-testing`

---

## ⛔ Final reminder

If a project file already names one of these helpers differently (e.g., `AppResult`
instead of `DataResult`, `SnackbarHelper` instead of `AppTopSnackbar`), USE the
existing name. This skill describes the SHAPE — not a rename rule.
