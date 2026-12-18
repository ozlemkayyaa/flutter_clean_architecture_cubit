import 'dart:async';
import 'dart:typed_data';

import 'package:app_architecture/core/auth/auth.dart';
import 'package:app_architecture/core/network/network.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/auth_fakes.dart';
import '../../support/network_fakes.dart';

void main() {
  const oldTokens = TokenPair(accessToken: 'old', refreshToken: 'refresh-1');
  const newTokens = TokenPair(accessToken: 'new', refreshToken: 'refresh-2');

  late FakeTokenStorage storage;
  late FakeHttpAdapter adapter;
  late int expiredCount;
  late int refreshCalls;

  // The server accepts only the newest access token.
  FakeHttpResponse authorizedOnly(String token, Object? authorization) =>
      authorization == 'Bearer $token'
      ? const FakeHttpResponse(200)
      : const FakeHttpResponse(401);

  DioNetworkManager buildManager({TokenRefresher? refreshTokens}) =>
      DioNetworkManager(
        baseUrl: 'https://api.test',
        httpClientAdapter: adapter,
        interceptors: (dio) => [
          AuthInterceptor(
            dio: dio,
            tokenStorage: storage,
            onSessionExpired: () => expiredCount++,
            refreshTokens: refreshTokens,
          ),
        ],
      );

  Future<NetworkResult<void>> get(DioNetworkManager manager) => manager.send(
    '/me',
    parser: ResponseParser.none,
    method: RequestType.get,
  );

  setUp(() {
    storage = FakeTokenStorage(oldTokens);
    expiredCount = 0;
    refreshCalls = 0;
    adapter = FakeHttpAdapter(
      (options) async =>
          authorizedOnly('new', options.headers['Authorization']),
    );
  });

  group('AuthInterceptor', () {
    test('attaches the stored access token to every request', () async {
      adapter.handler = (_) async => const FakeHttpResponse(200);

      await get(buildManager());

      expect(adapter.requests.single.headers['Authorization'], 'Bearer old');
    });

    test('sends no header when there is no session', () async {
      storage.tokens = null;
      adapter.handler = (_) async => const FakeHttpResponse(200);

      await get(buildManager());

      expect(adapter.requests.single.headers['Authorization'], isNull);
    });

    test('concurrent 401s share one refresh, then replay', () async {
      final gate = Completer<void>();
      final manager = buildManager(
        refreshTokens: (refreshToken) async {
          refreshCalls++;
          expect(refreshToken, 'refresh-1');
          await gate.future;
          return const TokenRefreshed(newTokens);
        },
      );

      final first = get(manager);
      final second = get(manager);
      await pumpEventQueue();
      gate.complete();
      final results = await Future.wait([first, second]);

      expect(refreshCalls, 1);
      expect(results.every((result) => result.isSuccess), true);
      expect(storage.tokens, newTokens);
      expect(expiredCount, 0);
    });

    test('a multipart request is replayed after the refresh', () async {
      final manager = buildManager(
        refreshTokens: (_) async => const TokenRefreshed(newTokens),
      );

      final result = await manager.sendFormData(
        '/avatar',
        parser: ResponseParser.none,
        method: RequestType.post,
        files: {
          'file': NetworkFileModel(
            bytes: Uint8List.fromList([1, 2, 3]),
            filename: 'avatar.png',
          ),
        },
      );

      expect(result, isA<NetworkSuccess<void>>());
      expect(adapter.requests, hasLength(2));
      expect(adapter.requests.last.headers['Authorization'], 'Bearer new');
    });

    test('a rejected refresh ends the session exactly once', () async {
      final manager = buildManager(
        refreshTokens: (_) async {
          refreshCalls++;
          return const TokenRefreshRejected();
        },
      );

      final results = await Future.wait([get(manager), get(manager)]);

      expect(results.any((result) => result.isSuccess), false);
      expect(refreshCalls, 1);
      expect(expiredCount, 1);
      expect(storage.tokens, isNull);
    });

    test('a refresh that cannot reach the server keeps the session', () async {
      final manager = buildManager(
        refreshTokens: (_) async => const TokenRefreshFailed(),
      );

      final result = await get(manager);

      expect(result.isSuccess, false);
      expect(expiredCount, 0);
      expect(storage.tokens, oldTokens);
    });

    test('a refresher that throws counts as a failed refresh', () async {
      final manager = buildManager(
        refreshTokens: (_) async => throw StateError('socket closed'),
      );

      final result = await get(manager);

      expect(result.isSuccess, false);
      expect(expiredCount, 0);
    });

    test('without a refresher a 401 ends the session', () async {
      final result = await get(buildManager());

      expect(result.isSuccess, false);
      expect(expiredCount, 1);
      expect(storage.tokens, isNull);
    });

    test('a refresh that lands after sign-out does not restore it', () async {
      final gate = Completer<void>();
      final manager = buildManager(
        refreshTokens: (_) async {
          await gate.future;
          return const TokenRefreshed(newTokens);
        },
      );

      final pending = get(manager);
      await pumpEventQueue();
      await storage.clear();
      gate.complete();
      final result = await pending;

      expect(result.isSuccess, false);
      expect(storage.tokens, isNull);
      expect(expiredCount, 0);
    });

    test('a rejected refresh of the old session keeps the new one', () async {
      const nextSession = TokenPair(
        accessToken: 'next',
        refreshToken: 'refresh-next',
      );
      final gate = Completer<void>();
      final manager = buildManager(
        refreshTokens: (_) async {
          await gate.future;
          return const TokenRefreshRejected();
        },
      );

      final pending = get(manager);
      await pumpEventQueue();
      storage.tokens = nextSession;
      gate.complete();
      await pending;

      expect(storage.tokens, nextSession);
      expect(expiredCount, 0);
    });

    test('a 401 without a session is just an error', () async {
      storage.tokens = null;

      final result = await get(buildManager());

      expect(result.isSuccess, false);
      expect(expiredCount, 0);
    });

    test('a request that skips auth has no token and no refresh', () async {
      final manager = buildManager(
        refreshTokens: (_) async {
          refreshCalls++;
          return const TokenRefreshed(newTokens);
        },
      );

      final result = await manager.send(
        '/sign-in',
        parser: ResponseParser.none,
        method: RequestType.post,
        extra: {AuthInterceptor.skipAuthKey: true},
      );

      expect(result.isSuccess, false);
      expect(adapter.requests.single.headers['Authorization'], isNull);
      expect(refreshCalls, 0);
      expect(storage.tokens, oldTokens);
    });
  });
}
