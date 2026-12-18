import 'dart:async';

import 'package:app_architecture/app/common/constants/cache_keys.dart';
import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/core/auth/auth.dart';
import 'package:app_architecture/core/cache/cache.dart';
import 'package:app_architecture/core/logger/app_logger.dart';
import 'package:app_architecture/core/result/result.dart';

/// Owns the signed-in session. [sessionEnded] has exactly one listener, set up
/// at app start: it resets every session participant and rebuilds the stack.
/// Sign-in screens call [saveSession]; the auth interceptor calls
/// [expireSession] after a rejected refresh.
abstract interface class AuthRepository {
  Stream<void> get sessionEnded;

  Future<bool> restoreSession();

  Future<Result> saveSession(TokenPair tokens);

  Future<Result> signOut();

  void expireSession();
}

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this._tokenStorage,
    required this._cacheManager,
  });

  final ITokenStorage _tokenStorage;
  final ICacheManager _cacheManager;
  final StreamController<void> _sessionEnded =
      StreamController<void>.broadcast();

  @override
  Stream<void> get sessionEnded => _sessionEnded.stream;

  @override
  Future<bool> restoreSession() async {
    try {
      await _dropPreviousInstallSession();
      return await _tokenStorage.read() != null;
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error(
        'Session could not be restored',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<Result> saveSession(TokenPair tokens) async {
    try {
      await _tokenStorage.save(tokens);
      return const SuccessResult();
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error(
        'Session could not be saved',
        error: error,
        stackTrace: stackTrace,
      );
      return ErrorResult(errorCode: AppErrorCode.cacheWrite.value);
    }
  }

  // The session ends even if clearing the keychain fails: staying signed in
  // after the user asked to leave is the worse outcome.
  @override
  Future<Result> signOut() async {
    try {
      await _tokenStorage.clear();
      return const SuccessResult();
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error(
        'Session could not be cleared',
        error: error,
        stackTrace: stackTrace,
      );
      return ErrorResult(errorCode: AppErrorCode.cacheWrite.value);
    } finally {
      expireSession();
    }
  }

  @override
  void expireSession() => _sessionEnded.add(null);

  /// The iOS Keychain keeps its items after the app is deleted; the Hive cache
  /// does not. Without the install marker this is a fresh install, and a
  /// session found in the keychain belongs to the previous one.
  Future<void> _dropPreviousInstallSession() async {
    if (_cacheManager.readBool(AppCacheKeys.installMarker) ?? false) return;
    await _tokenStorage.clear();
    await _cacheManager.writeBool(AppCacheKeys.installMarker, value: true);
  }

  Future<void> dispose() => _sessionEnded.close();
}
