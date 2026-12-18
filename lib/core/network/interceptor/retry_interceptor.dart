import 'dart:math';

import 'package:dio/dio.dart';

/// Retries only idempotent reads on transient failures, with exponential
/// backoff and jitter. Writes are never retried automatically: a POST that
/// timed out may already have been applied on the server. A timeout is not
/// retried either: each attempt would add a full timeout to the wait.
final class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required this.dio,
    this.maxRetries = 2,
    this.baseDelay = const Duration(milliseconds: 500),
    Random? random,
  }) : _random = random ?? Random();

  final Dio dio;
  final int maxRetries;
  final Duration baseDelay;
  final Random _random;

  static const Set<String> _idempotentReads = {'GET', 'HEAD'};
  static const Set<int> _transientStatusCodes = {502, 503, 504};
  static const String _attemptKey = 'retryAttempt';

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (!_shouldRetry(err)) return handler.next(err);

    final attempt = (err.requestOptions.extra[_attemptKey] as int? ?? 0) + 1;
    if (attempt > maxRetries) return handler.next(err);
    err.requestOptions.extra[_attemptKey] = attempt;

    await Future<void>.delayed(_delayFor(attempt));
    try {
      final response = await dio.fetch<dynamic>(err.requestOptions);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Duration _delayFor(int attempt) {
    final backoff = baseDelay * (1 << (attempt - 1));
    final jitterMs = baseDelay.inMilliseconds == 0
        ? 0
        : _random.nextInt(baseDelay.inMilliseconds);
    return backoff + Duration(milliseconds: jitterMs);
  }

  bool _shouldRetry(DioException err) {
    final method = err.requestOptions.method.toUpperCase();
    if (!_idempotentReads.contains(method)) return false;

    return switch (err.type) {
      DioExceptionType.connectionError => true,
      DioExceptionType.badResponse => _transientStatusCodes.contains(
        err.response?.statusCode,
      ),
      _ => false,
    };
  }
}
