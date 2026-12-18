import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_architecture/core/network/network.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/network_fakes.dart';

final class _ItemModel extends Equatable {
  const _ItemModel({required this.id});

  factory _ItemModel.fromMap(Map<String, dynamic> map) =>
      _ItemModel(id: ApiValue.requiredInt(map, 'id', _ItemModel));

  final int id;

  @override
  List<Object?> get props => [id];
}

void main() {
  late FakeHttpAdapter adapter;
  late DioNetworkManager manager;

  setUp(() {
    adapter = FakeHttpAdapter((_) async => const FakeHttpResponse(200));
    manager = DioNetworkManager(
      baseUrl: 'https://api.test',
      httpClientAdapter: adapter,
    );
  });

  Future<NetworkResult<List<_ItemModel>>> getList() => manager.send(
    '/items',
    parser: ResponseParser.list(_ItemModel.fromMap),
    method: RequestType.get,
  );

  group('DioNetworkManager', () {
    test('parses a list item by item and drops broken items', () async {
      adapter.handler = (_) async => const FakeHttpResponse(200, [
        {'id': 1},
        {'id': null},
        {'id': 3},
      ]);

      final result = await getList();

      expect(result, isA<NetworkSuccess<List<_ItemModel>>>());
      final items = (result as NetworkSuccess<List<_ItemModel>>).data;
      expect(items, const [_ItemModel(id: 1), _ItemModel(id: 3)]);
    });

    test('a single object that cannot be parsed is a parse failure', () async {
      adapter.handler = (_) async => const FakeHttpResponse(200, {'id': null});

      final result = await manager.send(
        '/items/1',
        parser: ResponseParser.object(_ItemModel.fromMap),
        method: RequestType.get,
      );

      final error = (result as NetworkFailure<_ItemModel>).error;
      expect(error.errorCode, NetworkErrorCodes.parse);
    });

    test('a body of the wrong shape is a parse failure', () async {
      adapter.handler = (_) async => const FakeHttpResponse(200, {'id': 1});

      final result = await getList();

      final error = (result as NetworkFailure<List<_ItemModel>>).error;
      expect(error.errorCode, NetworkErrorCodes.parse);
    });

    test('maps an error response into a failure with its status', () async {
      adapter.handler = (_) async => const FakeHttpResponse(422, {
        'message': 'Invalid',
        'errorCode': 'VALIDATION_ERROR',
      });

      final result = await getList();

      final error = (result as NetworkFailure<List<_ItemModel>>).error;
      expect(error.statusCode, 422);
      expect(error.errorCode, 'VALIDATION_ERROR');
    });

    test('maps a connection failure to the network error code', () async {
      adapter.handler = (options) async => throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );

      final result = await getList();

      final error = (result as NetworkFailure<List<_ItemModel>>).error;
      expect(error.errorCode, NetworkErrorCodes.connection);
    });

    test('without a base URL it fails before sending anything', () async {
      manager = DioNetworkManager(baseUrl: '', httpClientAdapter: adapter);

      final result = await getList();

      final error = (result as NetworkFailure<List<_ItemModel>>).error;
      expect(error.errorCode, NetworkErrorCodes.noBaseUrl);
      expect(adapter.requests, isEmpty);
    });

    test('sends per-request headers without touching base headers', () async {
      await manager.send(
        '/items',
        parser: ResponseParser.none,
        method: RequestType.post,
        headers: {'Idempotency-Key': 'abc'},
      );
      await manager.send(
        '/items',
        parser: ResponseParser.none,
        method: RequestType.post,
      );

      expect(adapter.requests.first.headers['Idempotency-Key'], 'abc');
      expect(adapter.requests.last.headers['Idempotency-Key'], isNull);
    });

    test('hands extra to the interceptors on both send paths', () async {
      await manager.send(
        '/items',
        parser: ResponseParser.none,
        method: RequestType.post,
        extra: {'flag': true},
      );
      await manager.sendFormData(
        '/uploads',
        parser: ResponseParser.none,
        method: RequestType.post,
        extra: {'flag': true},
      );

      expect(adapter.requests.map((request) => request.extra['flag']), [
        true,
        true,
      ]);
    });

    test('a request cancelled in flight ends as a cancelled failure', () async {
      final response = Completer<FakeHttpResponse>();
      adapter.handler = (_) => response.future;
      final cancelToken = NetworkCancelToken();

      final pending = manager.send(
        '/items',
        parser: ResponseParser.none,
        method: RequestType.get,
        cancelToken: cancelToken,
      );
      await pumpEventQueue();
      cancelToken.cancel();
      final result = await pending;
      response.complete(const FakeHttpResponse(200));

      expect(adapter.requests, hasLength(1));
      expect(
        (result as NetworkFailure<void>).error.errorCode,
        NetworkErrorCodes.cancelled,
      );
    });

    test('a token cancelled beforehand sends nothing', () async {
      final cancelToken = NetworkCancelToken()..cancel();

      final result = await manager.send(
        '/items',
        parser: ResponseParser.none,
        method: RequestType.get,
        cancelToken: cancelToken,
      );

      expect(adapter.requests, isEmpty);
      expect(
        (result as NetworkFailure<void>).error.errorCode,
        NetworkErrorCodes.cancelled,
      );
    });
  });

  group('DioNetworkManager.sendFormData', () {
    final bytes = Uint8List.fromList(List.filled(64, 7));

    test('sends fields and files and reports upload progress', () async {
      final progress = <(int, int)>[];

      final result = await manager.sendFormData(
        '/uploads',
        parser: ResponseParser.none,
        method: RequestType.post,
        fields: {'title': 'Photo'},
        files: {
          'file': NetworkFileModel(
            bytes: bytes,
            filename: 'photo.jpg',
            contentType: 'image/jpeg',
          ),
        },
        onSendProgress: (sent, total) => progress.add((sent, total)),
      );

      final formData = adapter.requests.single.data as FormData;
      final file = formData.files.single;
      expect(result, isA<NetworkSuccess<void>>());
      expect(formData.fields.single.key, 'title');
      expect(formData.fields.single.value, 'Photo');
      expect(file.key, 'file');
      expect(file.value.filename, 'photo.jpg');
      expect(file.value.contentType?.mimeType, 'image/jpeg');
      expect(file.value.length, bytes.length);
      expect(progress.last.$1, progress.last.$2);
      expect(progress.last.$2, greaterThan(bytes.length));
    });

    test('streams a file from its path', () async {
      final directory = Directory.systemTemp.createTempSync('upload_test');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/report.pdf')
        ..writeAsBytesSync(bytes);

      await manager.sendFormData(
        '/uploads',
        parser: ResponseParser.none,
        method: RequestType.post,
        files: {
          'file': NetworkFileModel.path(file.path, filename: 'report.pdf'),
        },
      );

      final formData = adapter.requests.single.data as FormData;
      expect(formData.files.single.value.filename, 'report.pdf');
      expect(formData.files.single.value.length, bytes.length);
    });

    test('a file that cannot be read is a failure, not a throw', () async {
      final result = await manager.sendFormData(
        '/uploads',
        parser: ResponseParser.none,
        method: RequestType.post,
        files: {
          'file': const NetworkFileModel.path(
            '/missing/report.pdf',
            filename: 'report.pdf',
          ),
        },
      );

      expect(adapter.requests, isEmpty);
      expect(
        (result as NetworkFailure<void>).error.errorCode,
        NetworkErrorCodes.unknown,
      );
    });
  });
}
