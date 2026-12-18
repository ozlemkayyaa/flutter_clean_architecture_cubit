import 'dart:async';

import 'package:app_architecture/app/features/data/repositories/example_repository.dart';
import 'package:app_architecture/core/network/network.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/example_fakes.dart';

void main() {
  final remoteExamples = [example(title: 'Remote')];
  final cachedExamples = [example(id: 2, title: 'Cached')];

  late FakeExampleRemoteDatasource remote;
  late FakeExampleLocalDatasource local;
  late ExampleRepository repository;

  setUp(() {
    remote = FakeExampleRemoteDatasource();
    local = FakeExampleLocalDatasource();
    repository = ExampleRepositoryImpl(
      remoteDatasource: remote,
      localDatasource: local,
    );
  });

  group('ExampleRepository.getExamples', () {
    test('getCachedExamples returns the saved list', () {
      expect(repository.getCachedExamples(), isNull);

      local.examples = cachedExamples;

      expect(repository.getCachedExamples(), cachedExamples);
    });

    test('returns remote examples and caches them when online', () async {
      remote.examplesResult = NetworkSuccess(remoteExamples);

      final result = await repository.getExamples();

      expect(result.success, true);
      expect(result.data, remoteExamples);
      expect(local.examples, remoteExamples);
    });

    test('falls back to the cache and keeps the backend error code', () async {
      local.examples = cachedExamples;
      remote.examplesResult = const NetworkFailure(
        NetworkErrorModel(message: 'Server error', errorCode: 'SERVER_ERROR'),
      );

      final result = await repository.getExamples();

      expect(result.success, false);
      expect(result.message, 'Server error');
      expect(result.errorCode, 'SERVER_ERROR');
      expect(result.data, cachedExamples);
    });

    test(
      'returns no data when the request fails and nothing is cached',
      () async {
        remote.examplesResult = const NetworkFailure(
          NetworkErrorModel(errorCode: NetworkErrorCodes.connection),
        );

        final result = await repository.getExamples();

        expect(result.data, isNull);
      },
    );
  });

  group('ExampleRepository.prefetchExamples', () {
    test('the next getExamples takes the prefetched response', () async {
      remote
        ..examplesResult = NetworkSuccess(remoteExamples)
        ..holdRequests = true;

      repository.prefetchExamples();
      final pending = repository.getExamples();
      remote.pendingExamples.single.complete(NetworkSuccess(remoteExamples));

      expect((await pending).data, remoteExamples);
      expect(local.examples, remoteExamples);
    });

    test('a later getExamples asks again', () async {
      remote.holdRequests = true;
      repository.prefetchExamples();
      final first = repository.getExamples();
      remote.pendingExamples.single.complete(NetworkSuccess(remoteExamples));
      await first;

      unawaited(repository.getExamples());

      expect(remote.pendingExamples, hasLength(2));
    });

    test('a prefetch from before a session reset is not handed over', () async {
      remote.holdRequests = true;
      repository.prefetchExamples();
      await repository.resetSession();

      final pending = repository.getExamples();
      remote.pendingExamples.first.complete(NetworkSuccess(remoteExamples));
      remote.pendingExamples.last.complete(NetworkSuccess(cachedExamples));

      expect(remote.pendingExamples, hasLength(2));
      expect((await pending).data, cachedExamples);
      expect(local.examples, cachedExamples);
    });
  });

  group('ExampleRepository.deleteExample', () {
    test('removes the item from the cache after a successful delete', () async {
      local.examples = [...remoteExamples, ...cachedExamples];

      final result = await repository.deleteExample(id: 1);

      expect(result.success, true);
      expect(local.examples, cachedExamples);
    });

    test('keeps the cache and the error code when the delete fails', () async {
      local.examples = cachedExamples;
      remote.deleteResult = const NetworkFailure(
        NetworkErrorModel(errorCode: NetworkErrorCodes.timeout),
      );

      final result = await repository.deleteExample(id: 2);

      expect(result.success, false);
      expect(result.errorCode, NetworkErrorCodes.timeout);
      expect(local.examples, cachedExamples);
    });
  });

  group('ExampleRepository.resetSession', () {
    test('clears the cached data of the previous user', () async {
      local.examples = cachedExamples;

      await repository.resetSession();

      expect(local.examples, isNull);
    });

    test('a list that lands after the reset is not cached', () async {
      remote.holdRequests = true;
      final pending = repository.getExamples();
      await pumpEventQueue();

      await repository.resetSession();
      remote.pendingExamples.single.complete(NetworkSuccess(remoteExamples));
      await pending;

      expect(local.examples, isNull);
    });
  });
}
