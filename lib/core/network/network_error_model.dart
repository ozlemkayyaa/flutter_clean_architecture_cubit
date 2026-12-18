import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

import 'api_value.dart';

class NetworkErrorModel extends Equatable {
  const NetworkErrorModel({this.message, this.errorCode, this.statusCode});

  factory NetworkErrorModel.parseError() => const NetworkErrorModel(
    message: 'Response could not be parsed',
    errorCode: NetworkErrorCodes.parse,
  );

  /// Never throws: this runs inside the client's catch block, so a strict cast
  /// on an unexpected error body would escape the Result boundary.
  factory NetworkErrorModel.fromDioException(DioException exception) {
    final body = ApiValue.mapOf(exception.response?.data);
    final statusCode = exception.response?.statusCode;
    return NetworkErrorModel(
      message: ApiValue.stringOf(body?['message']) ?? exception.message,
      errorCode:
          ApiValue.stringOf(body?['errorCode']) ??
          NetworkErrorCodes.fromType(exception.type) ??
          NetworkErrorCodes.fromStatus(statusCode),
      statusCode: statusCode,
    );
  }

  final String? message;
  final String? errorCode;
  final int? statusCode;

  static const String unknownMessage = 'Unknown error';

  @override
  List<Object?> get props => [message, errorCode, statusCode];
}

/// Codes the network layer produces itself. Backend codes arrive untouched in
/// [NetworkErrorModel.errorCode]; the app catalogs both.
final class NetworkErrorCodes {
  const NetworkErrorCodes._();

  static const String connection = 'NETWORK_ERROR';
  static const String timeout = 'TIMEOUT';
  static const String cancelled = 'CANCELLED';
  static const String parse = 'PARSE_ERROR';
  static const String unknown = 'UNKNOWN_ERROR';
  static const String unauthorized = 'UNAUTHORIZED';
  static const String notFound = 'NOT_FOUND';
  static const String server = 'SERVER_ERROR';

  /// No base URL is configured and the path is relative, so there is no
  /// server to send the request to. Nothing goes over the network.
  static const String noBaseUrl = 'NO_BASE_URL';

  static String? fromType(DioExceptionType type) => switch (type) {
    DioExceptionType.connectionError => connection,
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout => timeout,
    DioExceptionType.cancel => cancelled,
    DioExceptionType.badResponse => null,
    DioExceptionType.badCertificate || DioExceptionType.unknown => unknown,
  };

  static String? fromStatus(int? statusCode) => switch (statusCode) {
    401 => unauthorized,
    404 => notFound,
    final int code when code >= 500 => server,
    _ => null,
  };
}
