part of 'home_cubit.dart';

@freezed
abstract class HomeState with _$HomeState {
  const factory HomeState({
    @Default(true) bool isLoading,
    @Default(<ExampleModel>[]) List<ExampleModel> examples,
    AppErrorCode? error,
    @Default(false) bool isShowingCachedData,
  }) = _HomeState;
}
