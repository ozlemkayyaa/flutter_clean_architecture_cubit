part of 'splash_cubit.dart';

@freezed
abstract class SplashState with _$SplashState {
  const factory SplashState({
    @Default(false) bool isReady,
    @Default(false) bool isIntroFinished,
  }) = _SplashState;

  const SplashState._();

  bool get isCompleted => isReady && isIntroFinished;

  bool get isWaiting => isIntroFinished && !isReady;
}
