import 'package:app_architecture/core/network/network.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _badResponse(Object? body, {int statusCode = 500}) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: statusCode,
      data: body,
    ),
  );
}

void main() {
  group('NetworkErrorModel.fromDioException', () {
    test('keeps the backend message and code', () {
      final error = NetworkErrorModel.fromDioException(
        _badResponse({
          'message': 'Not found',
          'errorCode': 'NOT_FOUND',
        }, statusCode: 404),
      );

      expect(error.message, 'Not found');
      expect(error.errorCode, 'NOT_FOUND');
      expect(error.statusCode, 404);
    });

    test('never throws on an unexpected error body', () {
      final error = NetworkErrorModel.fromDioException(
        _badResponse({'message': 123, 'errorCode': false}),
      );

      expect(error.statusCode, 500);
      expect(error.message, '123');
    });

    test('derives a code from the HTTP status when the body has none', () {
      String? codeFor(int statusCode) => NetworkErrorModel.fromDioException(
        _badResponse(null, statusCode: statusCode),
      ).errorCode;

      expect(codeFor(401), NetworkErrorCodes.unauthorized);
      expect(codeFor(404), NetworkErrorCodes.notFound);
      expect(codeFor(503), NetworkErrorCodes.server);
      expect(codeFor(422), isNull);
    });

    test('derives a code from the failure type, not from message text', () {
      final error = NetworkErrorModel.fromDioException(
        DioException.connectionError(
          requestOptions: RequestOptions(path: '/x'),
          reason: 'offline',
        ),
      );

      expect(error.errorCode, NetworkErrorCodes.connection);
    });
  });
}
