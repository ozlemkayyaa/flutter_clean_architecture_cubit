import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_architecture/core/network_control/network_control.dart';
import 'package:dio/dio.dart';

final class FakeNetworkControl implements INetworkControl {
  final StreamController<ConnectionStatus> controller =
      StreamController<ConnectionStatus>.broadcast();
  ConnectionStatus status = ConnectionStatus.online;
  Error? checkFailure;
  int checkCalls = 0;

  @override
  Future<ConnectionStatus> checkConnection() async {
    checkCalls++;
    if (checkFailure case final error?) throw error;
    return status;
  }

  @override
  Stream<ConnectionStatus> get onStatusChange => controller.stream;

  void emit(ConnectionStatus next) {
    status = next;
    controller.add(next);
  }

  Future<void> dispose() => controller.close();
}

final class FakeHttpResponse {
  const FakeHttpResponse(this.statusCode, [this.body]);

  final int statusCode;
  final Object? body;
}

/// Dio transport double: every request is recorded, its body is read to the
/// end and it is answered by [handler]. Throw a [DioException] from the
/// handler to simulate a transport failure.
final class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);

  Future<FakeHttpResponse> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await requestStream?.drain<void>();
    final response = await handler(options);
    return ResponseBody.fromString(
      jsonEncode(response.body ?? const <String, dynamic>{}),
      response.statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
