import 'network_cancel_token.dart';
import 'network_file_model.dart';
import 'network_result.dart';
import 'request_type_enum.dart';
import 'response_parser.dart';

abstract interface class INetworkManager {
  /// [headers] apply to this request only (an idempotency key, a one-off
  /// locale); app-wide headers live in `NetworkConstants.baseHeaders`.
  /// [extra] is read by the interceptors (`AuthInterceptor.skipAuthKey`).
  /// Cancelling [cancelToken] ends the request with
  /// `NetworkErrorCodes.cancelled`.
  Future<NetworkResult<R>> send<R>(
    String path, {
    required ResponseParser<R> parser,
    required RequestType method,
    Map<String, dynamic>? queryParameters,
    Object? body,
    Map<String, String>? headers,
    Map<String, Object?>? extra,
    NetworkCancelToken? cancelToken,
  });

  /// [onSendProgress] receives the bytes sent so far and the total.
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
  });
}
