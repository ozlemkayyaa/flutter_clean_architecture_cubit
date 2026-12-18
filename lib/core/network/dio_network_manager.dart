import 'dart:async';

import 'package:dio/dio.dart';

import '../logger/app_logger.dart';
import 'i_network_manager.dart';
import 'interceptor/retry_interceptor.dart';
import 'network_cancel_token.dart';
import 'network_constants.dart';
import 'network_error_model.dart';
import 'network_file_model.dart';
import 'network_result.dart';
import 'request_type_enum.dart';
import 'response_parser.dart';

final class DioNetworkManager implements INetworkManager {
  /// [interceptors] receives the client's own [Dio] so an interceptor that
  /// replays requests (auth refresh) goes through the same pipeline. They run
  /// before retry and logging. [logPrint] never receives headers or request
  /// bodies: they carry tokens and passwords.
  DioNetworkManager({
    required String baseUrl,
    List<Interceptor> Function(Dio dio)? interceptors,
    bool enableRetry = false,
    void Function(Object object)? logPrint,
    HttpClientAdapter? httpClientAdapter,
  }) : _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: NetworkConstants.connectTimeout,
           receiveTimeout: NetworkConstants.receiveTimeout,
           sendTimeout: NetworkConstants.sendTimeout,
           headers: Map.of(NetworkConstants.baseHeaders),
         ),
       ) {
    if (httpClientAdapter != null) _dio.httpClientAdapter = httpClientAdapter;
    _dio.interceptors.addAll(interceptors?.call(_dio) ?? const []);
    if (enableRetry) {
      _dio.interceptors.add(RetryInterceptor(dio: _dio));
    }
    if (logPrint != null) {
      _dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          responseHeader: false,
          logPrint: logPrint,
        ),
      );
    }
  }

  final Dio _dio;

  @override
  Future<NetworkResult<R>> send<R>(
    String path, {
    required ResponseParser<R> parser,
    required RequestType method,
    Map<String, dynamic>? queryParameters,
    Object? body,
    Map<String, String>? headers,
    Map<String, Object?>? extra,
    NetworkCancelToken? cancelToken,
  }) {
    return _execute(
      path,
      parser: parser,
      method: method,
      queryParameters: queryParameters,
      data: body,
      headers: headers,
      extra: extra,
      cancelToken: cancelToken,
    );
  }

  @override
  Future<NetworkResult<R>> sendFormData<R>(
    String path, {
    required ResponseParser<R> parser,
    required RequestType method,
    Map<String, dynamic>? fields,
    Map<String, NetworkFileModel>? files,
    Map<String, String>? headers,
    Map<String, Object?>? extra,
    NetworkCancelToken? cancelToken,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final FormData formData;
    try {
      formData = FormData.fromMap({
        ...?fields,
        for (final MapEntry(:key, value: file) in (files ?? const {}).entries)
          key: await _multipartFile(file),
      });
    } on Object catch (e, stackTrace) {
      AppLogger.instance.error(
        'Form data for ${method.value} $path could not be built',
        error: e,
        stackTrace: stackTrace,
      );
      return const NetworkFailure(
        NetworkErrorModel(errorCode: NetworkErrorCodes.unknown),
      );
    }
    return await _execute(
      path,
      parser: parser,
      method: method,
      data: formData,
      headers: headers,
      extra: extra,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
    );
  }

  Future<MultipartFile> _multipartFile(NetworkFileModel file) async {
    final contentType = switch (file.contentType) {
      final type? => DioMediaType.parse(type),
      null => null,
    };
    if (file.path case final path?) {
      return await MultipartFile.fromFile(
        path,
        filename: file.filename,
        contentType: contentType,
      );
    }
    return MultipartFile.fromBytes(
      file.bytes ?? const [],
      filename: file.filename,
      contentType: contentType,
    );
  }

  CancelToken? _dioCancelToken(NetworkCancelToken? cancelToken) {
    if (cancelToken == null) return null;
    final dioToken = CancelToken();
    unawaited(cancelToken.whenCancelled.then((_) => dioToken.cancel()));
    return dioToken;
  }

  Future<NetworkResult<R>> _execute<R>(
    String path, {
    required ResponseParser<R> parser,
    required RequestType method,
    Map<String, dynamic>? queryParameters,
    Object? data,
    Map<String, String>? headers,
    Map<String, Object?>? extra,
    NetworkCancelToken? cancelToken,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    if (_dio.options.baseUrl.isEmpty && Uri.parse(path).host.isEmpty) {
      return const NetworkFailure(
        NetworkErrorModel(errorCode: NetworkErrorCodes.noBaseUrl),
      );
    }
    final Response<dynamic> response;
    try {
      response = await _dio.request<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: _dioCancelToken(cancelToken),
        onSendProgress: onSendProgress,
        options: Options(
          method: method.value,
          headers: headers,
          extra: extra,
        ),
      );
    } on DioException catch (e) {
      return NetworkFailure<R>(NetworkErrorModel.fromDioException(e));
    } on Object catch (e, stackTrace) {
      AppLogger.instance.error(
        'Unexpected failure on ${method.value} $path',
        error: e,
        stackTrace: stackTrace,
      );
      return const NetworkFailure(
        NetworkErrorModel(errorCode: NetworkErrorCodes.unknown),
      );
    }
    try {
      return NetworkSuccess<R>(parser.parse(response.data));
    } on Object catch (error) {
      AppLogger.instance.warning(
        '${method.value} $path could not be parsed',
        error: error,
      );
      return NetworkFailure<R>(NetworkErrorModel.parseError());
    }
  }
}
