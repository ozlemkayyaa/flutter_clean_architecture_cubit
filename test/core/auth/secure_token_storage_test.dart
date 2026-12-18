import 'package:app_architecture/core/auth/auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/auth_fakes.dart';

void main() {
  const tokens = TokenPair(accessToken: 'access', refreshToken: 'refresh');

  group('SecureTokenStorage', () {
    test('saves the pair as one value and reads it back', () async {
      FlutterSecureStorage.setMockInitialValues({});
      await SecureTokenStorage().save(tokens);

      expect(await SecureTokenStorage().read(), tokens);
    });

    test('clear removes the session', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final storage = SecureTokenStorage();
      await storage.save(tokens);

      await storage.clear();

      expect(await SecureTokenStorage().read(), isNull);
    });

    test('an unreadable stored value fails closed', () async {
      FlutterSecureStorage.setMockInitialValues({
        SecureTokenStorage.defaultKey: '{not json',
      });

      expect(await SecureTokenStorage().read(), isNull);
      expect(
        await const FlutterSecureStorage().read(
          key: SecureTokenStorage.defaultKey,
        ),
        isNull,
      );
    });

    test('a failed read keeps the session for the next read', () async {
      FlutterSecureStorage.setMockInitialValues({});
      await SecureTokenStorage().save(tokens);
      final secureStorage = FakeSecureStorage()
        ..readFailure = PlatformException(code: 'locked');
      final storage = SecureTokenStorage(storage: secureStorage);

      expect(await storage.read(), isNull);

      secureStorage.readFailure = null;
      expect(await storage.read(), tokens);
    });

    test('a stored value without an access token means signed out', () async {
      FlutterSecureStorage.setMockInitialValues({
        SecureTokenStorage.defaultKey: '{"refreshToken":"r"}',
      });

      expect(await SecureTokenStorage().read(), isNull);
    });
  });
}
