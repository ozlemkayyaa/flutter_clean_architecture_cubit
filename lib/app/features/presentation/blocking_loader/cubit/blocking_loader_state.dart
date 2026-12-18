part of 'blocking_loader_cubit.dart';

@freezed
abstract class BlockingLoaderState with _$BlockingLoaderState {
  const factory BlockingLoaderState({@Default(0) int activeCount}) =
      _BlockingLoaderState;

  const BlockingLoaderState._();

  bool get isBlocking => activeCount > 0;
}
