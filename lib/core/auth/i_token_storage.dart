import 'token_pair.dart';

abstract interface class ITokenStorage {
  Future<TokenPair?> read();

  /// Writes access and refresh token together; a kill between two separate
  /// writes would leave a new access token next to a revoked refresh token.
  Future<void> save(TokenPair tokens);

  Future<void> clear();
}
