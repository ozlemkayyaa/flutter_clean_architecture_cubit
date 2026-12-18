import 'package:app_architecture/core/network/network.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/network_fakes.dart';

void main() {
  late FakeHttpAdapter adapter;
  late Dio dio;

  setUp(() {
    var calls = 0;
    adapter = FakeHttpAdapter(
      (_) async => FakeHttpResponse(++calls == 1 ? 503 : 200),
    );
    dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    dio.interceptors.add(RetryInterceptor(dio: dio, baseDelay: Duration.zero));
  });

  group('RetryInterceptor', () {
    test('retries an idempotent read after a transient 503', () async {
      final response = await dio.get<dynamic>('/items');

      expect(response.statusCode, 200);
      expect(adapter.requests, hasLength(2));
    });

    test('never retries a write', () async {
      await expectLater(
        dio.post<dynamic>('/items'),
        throwsA(isA<DioException>()),
      );

      expect(adapter.requests, hasLength(1));
    });

    test('does not retry a client error', () async {
      adapter.handler = (_) async => const FakeHttpResponse(404);

      await expectLater(
        dio.get<dynamic>('/items'),
        throwsA(isA<DioException>()),
      );

      expect(adapter.requests, hasLength(1));
    });

    test('does not retry a timeout', () async {
      adapter.handler = (options) async => throw DioException.receiveTimeout(
        timeout: const Duration(seconds: 1),
        requestOptions: options,
      );

      await expectLater(
        dio.get<dynamic>('/items'),
        throwsA(isA<DioException>()),
      );

      expect(adapter.requests, hasLength(1));
    });

    test('gives up after maxRetries', () async {
      adapter.handler = (_) async => const FakeHttpResponse(503);

      await expectLater(
        dio.get<dynamic>('/items'),
        throwsA(isA<DioException>()),
      );

      expect(adapter.requests, hasLength(3));
    });
  });
}
