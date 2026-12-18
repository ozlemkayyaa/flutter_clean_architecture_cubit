import 'package:app_architecture/app/features/presentation/splash/cubit/splash_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/auth_fakes.dart';
import '../../../../support/example_fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeExampleRepository exampleRepository;
  late SplashCubit cubit;

  setUp(() {
    authRepository = FakeAuthRepository();
    exampleRepository = FakeExampleRepository();
    cubit = SplashCubit(
      authRepository: authRepository,
      exampleRepository: exampleRepository,
    );
  });

  tearDown(() async {
    await cubit.close();
    await authRepository.dispose();
  });

  group('SplashCubit', () {
    test('the constructor makes no request', () {
      expect(authRepository.restoreCalls, 0);
      expect(exampleRepository.prefetchCalls, 0);
      expect(cubit.state, const SplashState());
    });

    test('restores the session, prefetches the list and is ready', () async {
      await cubit.init();

      expect(authRepository.restoreCalls, 1);
      expect(exampleRepository.prefetchCalls, 1);
      expect(cubit.state.isReady, true);
      expect(cubit.state.isCompleted, false);
    });

    test('completes when the intro ends after it is ready', () async {
      await cubit.init();

      cubit.finishIntro();

      expect(cubit.state.isCompleted, true);
    });

    test('waits when the intro ends first, then completes', () async {
      cubit.finishIntro();

      expect(cubit.state.isWaiting, true);
      expect(cubit.state.isCompleted, false);

      await cubit.init();

      expect(cubit.state.isWaiting, false);
      expect(cubit.state.isCompleted, true);
    });

    test('does not prefetch or emit after close', () async {
      final pending = cubit.init();
      await cubit.close();

      await expectLater(pending, completes);
      expect(exampleRepository.prefetchCalls, 0);
    });
  });
}
