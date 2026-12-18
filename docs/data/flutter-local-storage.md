---
name: flutter-local-storage
description: >-
  Design and maintain what a Flutter app keeps on the device (Cubit +
  Repository + get_it, Hive / hive_ce, flutter_secure_storage): choosing the
  store by what the data is, one storage layer that owns the backend, typed
  key registries, models stored as JSON and decoded tolerantly, per-account
  scoping and logout clearing, encrypted token storage, startup that never
  hangs on a broken box, retired boxes and schema changes, injecting storage
  handles and testing local datasources. Use when adding a cache, a "recent
  searches" list, a pending token, a preference, offline data or token
  storage, or when asked "cache kur", "lokal kaydet", "Hive", "shared
  preferences", "token nerede saklanmalı", "logout sonrası eski veri",
  "uygulama açılışta takılıyor". Companion to flutter-clean-architecture,
  flutter-lifecycle-safety, flutter-testing, flutter-codegen.
---

# Flutter Local Storage — what lives on the device, and how

Local storage bugs surface months later: a token readable in a backup, a
"recent" list from the previous account, a box that cannot be opened after an
update and leaves the app on the splash forever. Read every stored value as
three questions: *who may read it, when does it die, and what happens when it
cannot be read?*

The project's `CLAUDE.md` and its existing storage code outrank this document.

---

## 🔴 Non-negotiable rules

1. **Pick the store by what the data is** (§1), not by what is already
   imported.
2. **One storage layer owns the backend.** Hive (or whatever) is imported in
   `core/storage/` and in local datasources only. Cubits, repositories and
   widgets never open a box or read a key.
3. **Keys are named constants**, one registry per box. A key that belongs to a
   user carries the account id.
4. **Models are stored as JSON**, through the model's own `toMap` / `fromMap`
   (or generated `toJson` / `fromJson`). No Hive type adapters or type ids for
   app models: they break on every field change.
5. **Reading never throws.** A missing, corrupt or old-format entry decodes to
   "nothing stored" and is dropped; it never crashes a screen.
6. **Per-user data dies with the session.** Either it is cleared on logout or
   its key is scoped by account id. Device-level data (device id, install
   flags) is the only thing that survives.
7. **Secrets never sit in a plain store.** Tokens go to secure storage or to an
   encrypted box whose key lives in secure storage. A secret is never copied to
   a second, weaker store "as a fallback".
8. **Startup never hangs on storage.** Every box is opened with
   open-or-reset; a second failure reaches `runApp` with an error screen.
9. **Storage handles are injected**, not top-level `late` globals, so tests
   need no real disk and no init order.

---

## 1) Choosing the store

| Data | Store | Dies |
|---|---|---|
| Access / refresh token, anything that authenticates | encrypted box (key in Keychain / Keystore via `flutter_secure_storage`) or `flutter_secure_storage` directly | logout, refresh rejection |
| Session-scoped preferences (last panel, display currency, synced timezone) | the token box, next to the session | with the session |
| Device-scoped flags and ids (device id, "permission asked", first open) | a device box | never (uninstall) |
| Pending work that must survive a restart (invite token until signup, push-token reset that failed offline) | device box, one named key each | when the work completes |
| Small user lists (recent searches, recent places, recent share targets) | one box per list, key = account id (+ bucket) | logout clears, or account-scoped keys |
| HTTP responses | the HTTP client's opt-in cache (`cacheFor:`), never a local datasource copy | TTL, write to the same resource, logout |
| Images, thumbnails | the image cache, bounded; private media cleared on logout | size bound, logout |
| Rendered / captured media | temp files owned by the producing flow, swept at cold start | flow end, cold start |
| Large or queried offline data (a feed offline, a message store) | a database (drift, isar), not a key-value box | its own policy |

`SharedPreferences` is a fine key-value store for non-secret flags in a project
that has no Hive; it is not a place for tokens, and a project should not run
both for the same job.

---

## 2) Layout

```
lib/core/storage/
├── app_storage.dart          # opens every box (open-or-reset), deletes retired ones
├── storage_keys.dart         # TokenBoxKeys, DeviceBoxKeys, … one registry per box
├── token_box.dart            # encrypted session box + key handling
└── token_key_store.dart      # the secure-storage key holder (interface + impl)

lib/app/features/data/datasources/local/<area>/
└── <name>_local_datasource.dart   # interface + impl; the only readers/writers of a box

lib/app/features/data/repositories/…   # combine remote + local; expose DataResult / streams
```

```dart
/// Keys of the session box. The auth interceptor reads, the auth local
/// datasource writes; both use these constants.
abstract final class TokenBoxKeys {
  static const String accessToken = 'accessToken';
  static const String refreshToken = 'refreshToken';
  static const String creatorPanel = 'creatorPanel';
}
```

- A key's `///` says what it holds and when it dies, when that is not obvious
  from its box.
- One box per concern (session, device, each recent list). One giant box with
  prefixed keys makes "clear everything of this kind" a scan.

---

## 3) Opening at startup

```dart
class AppStorage {
  AppStorage._(this.session, this.device, this.locationRecent);

  final Box<String> session;
  final Box<String> device;
  final Box<String> locationRecent;

  /// Boxes older versions opened and nothing reads any more.
  static const _retired = ['isLogin', 'rememberedCredentials'];

  static Future<AppStorage> open({required TokenKeyStore keyStore}) async {
    await Hive.initFlutter();
    for (final name in _retired) {
      await _ignoreFailure(() => Hive.deleteBoxFromDisk(name));
    }
    return AppStorage._(
      await _openOrReset(TokenBox.boxNames, () => TokenBox.open(keyStore)),
      await _openOrReset(['device'], () => Hive.openBox<String>('device')),
      await _openOrReset(['locationRecent'], () => Hive.openBox<String>('locationRecent')),
    );
  }

  /// Opens the box; if it cannot be opened, deletes it and opens it once more.
  /// Everything in these boxes can be rebuilt; a stuck launch is worse than
  /// losing it. A second failure propagates to the bootstrap error screen.
  static Future<Box<T>> _openOrReset<T>(List<String> names, Future<Box<T>> Function() open) async {
    try {
      return await open();
    } on Object catch (error, stackTrace) {
      AppLogger.instance.report('Box reset on open failure', error: error, stackTrace: stackTrace);
      for (final name in names) {
        await Hive.deleteBoxFromDisk(name);
      }
      return open();
    }
  }
}

// AppFunctions.init():
getIt.registerSingleton<AppStorage>(await AppStorage.open(keyStore: const SecureTokenKeyStore()));
```

- **Retiring a box:** remove its readers, add its name to `_retired`. A box
  that held credentials must be deleted from disk, not just forgotten.
- **Renaming a key or changing a stored shape:** read the old key once, write
  the new one, delete the old one; or bump a `version` field in the payload
  and treat older payloads as absent (§4).
- **Bootstrap order:** storage opens before the service locator registers
  anything that reads it; a failure here still ends in `runApp` with a plain
  localized error app (flutter-lifecycle-safety).

---

## 4) Storing models

```dart
/// Recent places of the location picker. No backend endpoint: kept on the
/// device per account and per [bucket] (post location / destination).
abstract class LocationRecentLocalDatasource {
  List<LocationSuggestion> readRecent(int accountId, {String bucket = ''});
  Future<void> saveRecent(int accountId, List<LocationSuggestion> places, {String bucket = ''});
}

class LocationRecentLocalDatasourceImpl implements LocationRecentLocalDatasource {
  LocationRecentLocalDatasourceImpl({required Box<String> box}) : _box = box;

  final Box<String> _box;
  static const int _maxItems = 10;

  @override
  List<LocationSuggestion> readRecent(int accountId, {String bucket = ''}) {
    final raw = _box.get(_key(accountId, bucket));
    if (raw == null || raw.isEmpty) return const [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(LocationSuggestion.fromMap)
          .where((place) => place.id.isNotEmpty)
          .toList(growable: false);
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> saveRecent(int accountId, List<LocationSuggestion> places, {String bucket = ''}) =>
      _box.put(_key(accountId, bucket), jsonEncode(places.take(_maxItems).map((p) => p.toMap()).toList()));

  static String _key(int accountId, String bucket) => bucket.isEmpty ? '$accountId' : '$accountId:$bucket';
}
```

- **`Box<String>` + JSON** keeps the box schema-free: a new optional field is
  just absent in old entries, and `fromMap` already tolerates absence.
- **Catch `Object`, not `FormatException`.** A shape change between versions
  throws `TypeError` from a cast.
- **Validate after decoding** (non-empty id, resolved place): an entry that
  decodes but is useless is dropped the same way.
- **Bound every list** at write time. A recent list without a cap grows for the
  life of the install.
- **Domain state is not the storage shape.** A cubit's state is never written
  as is; the datasource stores the model (or a small DTO) and the cubit
  rebuilds state from it.
- When the payload's meaning changes, add `"v": 2` and treat other versions as
  absent rather than migrating clever guesses.

---

## 5) Secrets and encryption

- **Tokens:** an encrypted box (`HiveAesCipher`) with a 32-byte key from
  `Hive.generateSecureKey()`, stored base64 in `flutter_secure_storage`, or
  the tokens themselves in secure storage. The access/refresh pair is written
  and deleted together (`putAll` / `deleteAll`).
- **Key unreadable or invalid** (restored to a new device, corrupt Keystore):
  delete the key, generate a new one, start with an empty box. The user signs
  in again. Prefer this fail-closed behaviour. A project that chooses a
  temporary unencrypted fallback (e.g. Keystore unavailable before first
  unlock) documents why in the box's `///`, moves the session back as soon as
  the key reads again, and never keeps the fallback silently.
- **Migrating from a plain box:** on first open with a key, copy the old
  box's entries into the encrypted one and delete the old box from disk.
- **Never** a SharedPreferences / plain-box copy of a token "in case Hive
  breaks". A broken session store means sign in again; a token in a plain
  store is readable from backups and rooted devices.
- Credentials (email + password "remember me") are not stored. Use the
  platform's password manager autofill.
- **iOS Keychain survives uninstall.** A reinstalled app finds the old key but
  no box: treat "key present, box empty" as a fresh install.

---

## 6) Session end

On logout and on refresh rejection, in one place (the auth local datasource's
`clear()` plus the session reset):

- session box: `deleteAll([...TokenBoxKeys])`;
- every user-scoped box whose keys are not account-scoped, or all of them when
  privacy requires it (shared devices);
- the HTTP cache, private image cache entries, WebView cookies, push-token
  registration (flutter-lifecycle-safety §3);
- in-memory pending items held for the previous account (a link waiting for
  the shell).

Device-scoped boxes stay. A test signs in as A, writes, logs out, signs in as B
and asserts B reads nothing of A's.

---

## 7) Injection and testing

```dart
// datasources_setup.dart
getIt.registerLazySingleton<LocationRecentLocalDatasource>(
  () => LocationRecentLocalDatasourceImpl(box: getIt<AppStorage>().locationRecent),
);
```

- A datasource takes its `Box` (or `AppStorage`) in the constructor. Top-level
  `late Box<String> xBox` globals force every test to run the real init and
  make the order of setup a hidden dependency.
- **Datasource tests:** `Hive.init(tempDir.path)` in `setUp`, open the box,
  pass it in, `Hive.close()` + delete the temp dir in `tearDown`. Assert:
  round-trip, corrupt JSON → empty, old shape → empty, cap respected,
  account A's key invisible to account B.
- **Repository and cubit tests** use a hand-written fake of the local
  datasource interface (an in-memory map), never a real box.
- **Token box tests:** a fake `TokenKeyStore` that can fail on read, return
  garbage, or be empty; assert the fail-closed path and the legacy migration.

---

## Self-check

- [ ] The store matches the data (§1); no token or credential in a plain store, no copy of a secret as fallback.
- [ ] Only `core/storage/` and local datasources import the storage package.
- [ ] Keys come from a registry; user data is account-scoped or cleared on logout.
- [ ] Stored models are JSON through `toMap`/`fromMap`; decoding catches `Object` and drops bad entries; lists are capped.
- [ ] Every box opens with open-or-reset; retired boxes are deleted from disk; bootstrap failure shows an error app.
- [ ] Token pair written and deleted atomically; unreadable key → new key, empty box.
- [ ] Storage handles are injected; datasource tests use a temp-dir box; upper layers use fakes.
