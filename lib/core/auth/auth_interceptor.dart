import 'package:dio/dio.dart';

import 'i_token_storage.dart';
import 'token_pair.dart';
import 'token_refresh_result.dart';

/// Attaches the stored access token to every request and, on a 401, runs a
/// single-flight refresh: concurrent 401s wait on one refresh, then replay.
/// Only a rejected refresh (or no way to refresh) ends the session; a refresh
/// that could not reach the server keeps it.
final class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._dio,
    required this._tokenStorage,
    required this._onSessionExpired,
    this._refreshTokens,
  });

  /// Set on a request's `extra` to send it without a token and without
  /// refresh handling (sign-in, the refresh call itself).
  static const String skipAuthKey = 'skipAuth';

  static const String _retriedKey = 'authRetried';
  static const String _authorizationHeader = 'Authorization';
  static const String _bearerPrefix = 'Bearer ';
  static const int _unauthorizedStatusCode = 401;

  final Dio _dio;
  final ITokenStorage _tokenStorage;
  final void Function() _onSessionExpired;
  final TokenRefresher? _refreshTokens;

  Future<TokenRefreshResult>? _refreshing;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[skipAuthKey] == true) return handler.next(options);
    try {
      final tokens = await _tokenStorage.read();
      if (tokens != null) {
        options.headers[_authorizationHeader] =
            '$_bearerPrefix${tokens.accessToken}';
      }
      handler.next(options);
    } on Object catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // Every path completes the handler: an exception escaping here would leave
  // the request, and everything waiting on the refresh, hanging forever.
  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != _unauthorizedStatusCode ||
        options.extra[skipAuthKey] == true ||
        options.extra[_retriedKey] == true) {
      return handler.next(err);
    }
    try {
      final current = await _tokenStorage.read();
      if (current == null) return handler.next(err);
      if (_bearerOf(options) != current.accessToken) {
        return handler.resolve(await _replay(options));
      }
      switch (await _refreshOnce(current)) {
        case TokenRefreshed():
          handler.resolve(await _replay(options));
        case TokenRefreshRejected() || TokenRefreshFailed():
          handler.next(err);
      }
    } on DioException catch (replayError) {
      handler.next(replayError);
    } on Object catch (error, stackTrace) {
      handler.next(
        DioException(
          requestOptions: options,
          response: err.response,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  Future<TokenRefreshResult> _refreshOnce(TokenPair session) =>
      _refreshing ??= _refresh(
        session,
      ).whenComplete(() => _refreshing = null);

  Future<TokenRefreshResult> _refresh(TokenPair session) async {
    final refresh = _refreshTokens;
    final refreshToken = session.refreshToken;
    final result = refresh == null || refreshToken == null
        ? const TokenRefreshRejected()
        : await _callRefresher(refresh, refreshToken);
    // A sign-out or another sign-in during the refresh replaced the session:
    // this outcome belongs to the old one and must not save, clear or expire.
    if (await _tokenStorage.read() != session) {
      return const TokenRefreshRejected();
    }
    switch (result) {
      case TokenRefreshed(:final tokens):
        await _tokenStorage.save(tokens);
      case TokenRefreshRejected():
        await _tokenStorage.clear();
        _onSessionExpired();
      case TokenRefreshFailed():
        break;
    }
    return result;
  }

  Future<TokenRefreshResult> _callRefresher(
    TokenRefresher refresh,
    String refreshToken,
  ) async {
    try {
      return await refresh(refreshToken);
    } on Object {
      return const TokenRefreshFailed();
    }
  }

  // The body is rebuilt for multipart requests: a FormData stream cannot be
  // sent twice.
  Future<Response<dynamic>> _replay(RequestOptions options) {
    options.extra[_retriedKey] = true;
    final data = options.data;
    if (data is FormData) options.data = data.clone();
    return _dio.fetch<dynamic>(options);
  }

  String? _bearerOf(RequestOptions options) {
    final header = options.headers[_authorizationHeader];
    if (header is! String || !header.startsWith(_bearerPrefix)) return null;
    return header.substring(_bearerPrefix.length);
  }
}
