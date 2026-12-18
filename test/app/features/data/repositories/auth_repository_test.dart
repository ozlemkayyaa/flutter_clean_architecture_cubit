import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/features/data/repositories/auth_repository.dart';
import 'package:app_architecture/core/auth/auth.dart';
import 'package:app_architecture/core/cache/cache.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/auth_fakes.dart';
import '../../../../support/fake_cache_strategy.dart';

void main() {
  const tokens = TokenPair(accessToken: 'a', refreshToken: 'r');

  late FakeTokenStorage storage;
  late CacheManager cacheManager;
  late AuthRepositoryImpl repository;
  late int endedCount;

  setUp(() {
    storage = FakeTokenStorage();
    cacheManager = CacheManager(strategy: FakeCacheStrategy());
    repository = AuthRepositoryImpl(
      tokenStorage: storage,
      cacheManager: cacheManager,
    );
    endedCount = 0;
    repository.sessionEnded.listen((_) => endedCount++);
  });

  tearDown(() => repository.dispose());

  group('AuthRepository', () {
    test('restoreSession reports whether tokens are stored', () async {
      expect(await repository.restoreSession(), false);
      await repository.saveSession(tokens);
      expect(await repository.restoreSession(), true);
    });

    test('a fresh install drops the session the keychain kept', () async {
      storage.tokens = tokens;

      expect(await repository.restoreSession(), false);
      expect(storage.tokens, isNull);
    });

    test('later launches keep the session', () async {
      await repository.restoreSession();
      await repository.saveSession(tokens);
      final nextLaunch = AuthRepositoryImpl(
        tokenStorage: storage,
        cacheManager: cacheManager,
      );
      addTearDown(nextLaunch.dispose);

      expect(await nextLaunch.restoreSession(), true);
      expect(storage.clearCalls, 1);
    });

    test('an unreadable keychain means no session, not a crash', () async {
      storage.failure = StateError('keystore unavailable');

      expect(await repository.restoreSession(), false);
    });

    test('signOut clears the tokens and ends the session', () async {
      await repository.saveSession(tokens);

      final result = await repository.signOut();
      await pumpEventQueue();

      expect(result.success, true);
      expect(storage.tokens, isNull);
      expect(endedCount, 1);
    });

    test('signOut still ends the session when clearing fails', () async {
      storage.failure = StateError('keystore unavailable');

      final result = await repository.signOut();
      await pumpEventQueue();

      expect(result.errorCode, AppErrorCode.cacheWrite.value);
      expect(endedCount, 1);
    });

    test('expireSession notifies the session-end listener', () async {
      repository.expireSession();
      await pumpEventQueue();

      expect(endedCount, 1);
    });
  });
}
