import 'dart:async';

import 'package:app_architecture/app/features/data/repositories/auth_repository.dart';
import 'package:app_architecture/core/auth/auth.dart';
import 'package:app_architecture/core/result/result.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Reads through to the mock values until [readFailure] is set.
final class FakeSecureStorage extends FlutterSecureStorage {
  Exception? readFailure;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (readFailure case final failure?) throw failure;
    return await super.read(key: key);
  }
}

final class FakeTokenStorage implements ITokenStorage {
  FakeTokenStorage([this.tokens]);

  TokenPair? tokens;
  Error? failure;
  int clearCalls = 0;

  @override
  Future<TokenPair?> read() async {
    if (failure case final error?) throw error;
    return tokens;
  }

  @override
  Future<void> save(TokenPair tokens) async {
    if (failure case final error?) throw error;
    this.tokens = tokens;
  }

  @override
  Future<void> clear() async {
    clearCalls++;
    if (failure case final error?) throw error;
    tokens = null;
  }
}

final class FakeAuthRepository implements AuthRepository {
  final StreamController<void> _sessionEnded =
      StreamController<void>.broadcast();
  bool hasSession = false;
  int restoreCalls = 0;

  @override
  Stream<void> get sessionEnded => _sessionEnded.stream;

  @override
  Future<bool> restoreSession() async {
    restoreCalls++;
    return hasSession;
  }

  @override
  Future<Result> saveSession(TokenPair tokens) async {
    hasSession = true;
    return const SuccessResult();
  }

  @override
  Future<Result> signOut() async {
    hasSession = false;
    expireSession();
    return const SuccessResult();
  }

  @override
  void expireSession() => _sessionEnded.add(null);

  Future<void> dispose() => _sessionEnded.close();
}
