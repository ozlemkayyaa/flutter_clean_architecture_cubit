import 'token_pair.dart';

/// Outcome of a refresh call. The distinction between [TokenRefreshRejected]
/// and [TokenRefreshFailed] decides whether the user is signed out: a refresh
/// that could not reach the server keeps the session.
sealed class TokenRefreshResult {
  const TokenRefreshResult();
}

final class TokenRefreshed extends TokenRefreshResult {
  const TokenRefreshed(this.tokens);

  final TokenPair tokens;
}

final class TokenRefreshRejected extends TokenRefreshResult {
  const TokenRefreshRejected();
}

final class TokenRefreshFailed extends TokenRefreshResult {
  const TokenRefreshFailed();
}

/// Calls the backend's refresh endpoint. It must not go through the
/// interceptor it serves: use a separate client, or send the request with
/// `extra: {AuthInterceptor.skipAuthKey: true}`.
typedef TokenRefresher = Future<TokenRefreshResult> Function(
  String refreshToken,
);
