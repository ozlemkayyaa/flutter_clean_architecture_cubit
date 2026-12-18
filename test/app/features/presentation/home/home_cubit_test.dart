import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:app_architecture/app/features/presentation/home/cubit/home_cubit.dart';
import 'package:app_architecture/core/network/network.dart';
import 'package:app_architecture/core/network_control/network_control.dart';
import 'package:app_architecture/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/example_fakes.dart';
import '../../../../support/network_fakes.dart';

void main() {
  final examples = [example(title: 'First'), example(id: 2, title: 'Second')];

  late FakeExampleRepository repository;
  late FakeNetworkControl networkControl;
  late HomeCubit cubit;

  HomeCubit buildCubit() => HomeCubit(
    exampleRepository: repository,
    networkControl: networkControl,
  );

  setUp(() {
    repository = FakeExampleRepository();
    networkControl = FakeNetworkControl();
    cubit = buildCubit();
  });

  tearDown(() async {
    await cubit.close();
    await networkControl.dispose();
  });

  group('HomeCubit', () {
    test('the constructor starts no work; load fetches and listens', () async {
      expect(repository.getExamplesCalls, 0);
      expect(networkControl.checkCalls, 0);

      await cubit.load();

      expect(repository.getExamplesCalls, 1);
      expect(networkControl.checkCalls, 1);
    });

    test('shows the cached list at once, then the fresh one', () async {
      repository
        ..cachedExamples = [examples.first]
        ..holdRequests = true;

      final pending = cubit.getExamples();

      expect(cubit.state.examples, [examples.first]);
      expect(cubit.state.isLoading, false);
      expect(cubit.state.isShowingCachedData, false);

      repository.pendingExamples.single.complete(
        SuccessDataResult<List<ExampleModel>>(data: examples),
      );
      await pending;

      expect(cubit.state.examples, examples);
    });

    test('shows cached data with a notice instead of an error', () async {
      repository.examplesResult = ErrorDataResult<List<ExampleModel>>(
        message: 'offline',
        errorCode: NetworkErrorCodes.connection,
        data: examples,
      );

      await cubit.getExamples();

      expect(cubit.state.examples, examples);
      expect(cubit.state.isShowingCachedData, true);
      expect(cubit.state.error, isNull);
      expect(cubit.state.isLoading, false);
    });

    test('keeps the mapped error code when nothing is cached', () async {
      repository.examplesResult = const ErrorDataResult<List<ExampleModel>>(
        message: 'raw backend text',
        errorCode: NetworkErrorCodes.connection,
      );

      await cubit.getExamples();

      expect(cubit.state.error, AppErrorCode.network);
    });

    test('a failed refresh keeps the list on screen', () async {
      repository.examplesResult = SuccessDataResult<List<ExampleModel>>(
        data: examples,
      );
      await cubit.getExamples();
      repository.examplesResult = const ErrorDataResult<List<ExampleModel>>(
        message: 'timeout',
        errorCode: NetworkErrorCodes.timeout,
      );

      await cubit.getExamples();

      expect(cubit.state.examples, examples);
      expect(cubit.state.error, isNull);
      expect(cubit.state.isShowingCachedData, true);
    });

    test('refreshing an empty list keeps it on screen', () async {
      await cubit.getExamples();
      repository.holdRequests = true;

      final pending = cubit.getExamples();

      expect(cubit.state.isLoading, false);

      repository.pendingExamples.single.complete(
        SuccessDataResult<List<ExampleModel>>(data: examples),
      );
      await pending;

      expect(cubit.state.examples, examples);
    });

    test('a retry after an error shows the loader again', () async {
      repository.examplesResult = const ErrorDataResult<List<ExampleModel>>(
        message: 'offline',
      );
      await cubit.getExamples();
      repository.holdRequests = true;

      final pending = cubit.getExamples();

      expect(cubit.state.isLoading, true);
      expect(cubit.state.error, isNull);

      repository.pendingExamples.single.complete(
        SuccessDataResult<List<ExampleModel>>(data: examples),
      );
      await pending;

      expect(cubit.state.isLoading, false);
    });

    test('a later success clears the error', () async {
      repository.examplesResult = const ErrorDataResult<List<ExampleModel>>(
        message: 'offline',
      );
      await cubit.getExamples();
      repository.examplesResult = SuccessDataResult<List<ExampleModel>>(
        data: examples,
      );

      await cubit.getExamples();

      expect(cubit.state.error, isNull);
      expect(cubit.state.examples, examples);
    });

    test('a stale response does not overwrite a newer one', () async {
      repository.holdRequests = true;
      final first = cubit.getExamples();
      final second = cubit.getExamples();

      repository.pendingExamples[1].complete(
        SuccessDataResult<List<ExampleModel>>(data: [examples.last]),
      );
      await second;
      repository.pendingExamples[0].complete(
        SuccessDataResult<List<ExampleModel>>(data: examples),
      );
      await first;

      expect(cubit.state.examples, [examples.last]);
    });

    test('a response after close does not throw', () async {
      repository.holdRequests = true;
      final pending = cubit.getExamples();
      await cubit.close();

      repository.pendingExamples.single.complete(
        SuccessDataResult<List<ExampleModel>>(data: examples),
      );

      await expectLater(pending, completes);
    });

    test(
      'deleteExample keeps the item and returns the code on failure',
      () async {
        repository
          ..examplesResult = SuccessDataResult<List<ExampleModel>>(
            data: examples,
          )
          ..deleteResult = const ErrorResult(
            message: 'raw',
            errorCode: NetworkErrorCodes.timeout,
          );
        await cubit.getExamples();

        final error = await cubit.deleteExample(examples.first);

        expect(error, AppErrorCode.timeout);
        expect(cubit.state.examples, examples);
      },
    );

    test(
      'deleteExample removes the item and returns null on success',
      () async {
        repository.examplesResult = SuccessDataResult<List<ExampleModel>>(
          data: examples,
        );
        await cubit.getExamples();

        final error = await cubit.deleteExample(examples.first);

        expect(error, isNull);
        expect(cubit.state.examples, [examples.last]);
        expect(repository.deletedIds, [1]);
      },
    );

    test('refreshes the list when the connection comes back', () async {
      networkControl.status = ConnectionStatus.offline;
      await cubit.load();
      expect(repository.getExamplesCalls, 1);

      networkControl.emit(ConnectionStatus.online);
      await pumpEventQueue();

      expect(repository.getExamplesCalls, 2);
    });

    test('does not refresh when an online status repeats', () async {
      await cubit.load();

      networkControl.emit(ConnectionStatus.online);
      await pumpEventQueue();

      expect(repository.getExamplesCalls, 1);
    });
  });
}
