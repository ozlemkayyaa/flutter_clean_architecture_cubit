import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../logger/app_logger.dart';
import 'i_token_storage.dart';
import 'token_pair.dart';

/// Keychain / Keystore backed session storage. The pair is stored as one JSON
/// value so it is written and deleted atomically, and kept in memory after the
/// first read so the auth interceptor does not hit the keychain per request.
/// On iOS the item is readable after the first unlock, so a launch behind the
/// lock screen (a push, a background fetch) finds the session, and it never
/// leaves the device in a backup.
final class SecureTokenStorage implements ITokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage, this.key = defaultKey})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  static const String defaultKey = 'session_tokens';

  final FlutterSecureStorage _storage;
  final String key;

  TokenPair? _cached;
  bool _loaded = false;

  @override
  Future<TokenPair?> read() async {
    if (_loaded) return _cached;
    final String? raw;
    try {
      raw = await _storage.read(key: key);
    } on Object catch (error, stackTrace) {
      // The store itself failed (keychain not available yet): the session is
      // still in it, so nothing is deleted and the next read asks again.
      AppLogger.instance.error(
        'Stored session could not be read',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
    try {
      _cached = raw == null ? null : TokenPair.tryFromMap(jsonDecode(raw));
    } on FormatException {
      // Fail closed: a value that is not a session is dropped and the user
      // signs in again. The exception quotes the stored value, so it is not
      // logged.
      AppLogger.instance.error('Stored session is corrupt; clearing it');
      _cached = null;
      await _deleteQuietly();
    }
    _loaded = true;
    return _cached;
  }

  @override
  Future<void> save(TokenPair tokens) async {
    await _storage.write(key: key, value: jsonEncode(tokens.toMap()));
    _cached = tokens;
    _loaded = true;
  }

  @override
  Future<void> clear() async {
    _cached = null;
    _loaded = true;
    await _storage.delete(key: key);
  }

  Future<void> _deleteQuietly() async {
    try {
      await _storage.delete(key: key);
    } on Object {
      return;
    }
  }
}
