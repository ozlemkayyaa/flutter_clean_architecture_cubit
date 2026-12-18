import 'dart:async';

import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:app_architecture/app/features/data/repositories/example_repository.dart';
import 'package:app_architecture/core/network_control/network_control.dart';
import 'package:app_architecture/core/result/result.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'home_cubit.freezed.dart';
part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required this._exampleRepository,
    required this._networkControl,
  }) : super(const HomeState());

  final ExampleRepository _exampleRepository;
  final INetworkControl _networkControl;
  StreamSubscription<void>? _reconnectSubscription;
  int _examplesRequest = 0;

  // Listeyi yükler; bağlantı geri gelince sessizce yenilemeye başlar.
  Future<void> load() {
    _reconnectSubscription ??= _networkControl.onReconnected.listen(
      (_) => unawaited(getExamples()),
    );
    return getExamples();
  }

  // Önce cache'teki listeyi gösterir, sonra çeker; eski isteğin sonucunu atar.
  Future<void> getExamples() async {
    final request = ++_examplesRequest;
    final examples = state.examples.isEmpty
        ? _exampleRepository.getCachedExamples() ?? state.examples
        : state.examples;
    final hasNothingToShow = state.isLoading || state.error != null;
    emit(
      state.copyWith(
        isLoading: hasNothingToShow && examples.isEmpty,
        examples: examples,
        error: null,
      ),
    );
    final result = await _exampleRepository.getExamples();
    if (isClosed || request != _examplesRequest) return;
    switch (result) {
      case SuccessDataResult<List<ExampleModel>>(:final data):
        emit(
          state.copyWith(
            isLoading: false,
            examples: data,
            isShowingCachedData: false,
          ),
        );
      case ErrorDataResult<List<ExampleModel>>(:final data?):
        emit(
          state.copyWith(
            isLoading: false,
            examples: data,
            isShowingCachedData: true,
          ),
        );
      case ErrorDataResult<List<ExampleModel>>() when state.examples.isNotEmpty:
        emit(state.copyWith(isLoading: false, isShowingCachedData: true));
      case ErrorDataResult<List<ExampleModel>>():
        emit(state.copyWith(isLoading: false, error: result.appErrorCode));
    }
  }

  // Öğeyi siler; başarıda listeden çıkarır, hatada hata kodunu döner.
  Future<AppErrorCode?> deleteExample(ExampleModel example) async {
    final id = example.id;
    final result = await _exampleRepository.deleteExample(id: id);
    if (!result.success) return result.appErrorCode;
    if (!isClosed) {
      emit(
        state.copyWith(
          examples: state.examples.where((e) => e.id != id).toList(),
        ),
      );
    }
    return null;
  }

  // Cubit kapanırken bağlantı dinleyicisini serbest bırakır.
  @override
  Future<void> close() async {
    await _reconnectSubscription?.cancel();
    await super.close();
  }
}
