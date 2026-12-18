import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'blocking_loader_cubit.freezed.dart';
part 'blocking_loader_state.dart';

class BlockingLoaderCubit extends Cubit<BlockingLoaderState> {
  BlockingLoaderCubit() : super(const BlockingLoaderState());

  // İşlem bitene dek ekranı kilitler; iç içe çağrıları sayaçla izler.
  Future<T> run<T>(Future<T> Function() action) async {
    emit(state.copyWith(activeCount: state.activeCount + 1));
    try {
      return await action();
    } finally {
      if (!isClosed) emit(state.copyWith(activeCount: state.activeCount - 1));
    }
  }
}
