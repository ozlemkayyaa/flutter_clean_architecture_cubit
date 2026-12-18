import 'dart:async';

import 'package:app_architecture/app/features/presentation/blocking_loader/cubit/blocking_loader_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BlockingLoaderCubit cubit;

  setUp(() => cubit = BlockingLoaderCubit());
  tearDown(() => cubit.close());

  group('BlockingLoaderCubit', () {
    test('blocks while the action runs and returns its result', () async {
      final gate = Completer<String>();
      final run = cubit.run(() => gate.future);
      expect(cubit.state.isBlocking, true);

      gate.complete('done');

      expect(await run, 'done');
      expect(cubit.state.isBlocking, false);
    });

    test('stays blocked until every nested action finished', () async {
      final first = Completer<void>();
      final second = Completer<void>();
      final runs = [
        cubit.run(() => first.future),
        cubit.run(() => second.future),
      ];

      first.complete();
      await runs.first;
      expect(cubit.state.isBlocking, true);

      second.complete();
      await runs.last;
      expect(cubit.state.isBlocking, false);
    });

    test('releases the lock when the action throws', () async {
      await expectLater(
        cubit.run<void>(() async => throw StateError('failed')),
        throwsStateError,
      );

      expect(cubit.state.isBlocking, false);
    });
  });
}
