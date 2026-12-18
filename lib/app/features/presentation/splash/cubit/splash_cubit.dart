import 'package:app_architecture/app/features/data/repositories/auth_repository.dart';
import 'package:app_architecture/app/features/data/repositories/example_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'splash_cubit.freezed.dart';
part 'splash_state.dart';

class SplashCubit extends Cubit<SplashState> {
  SplashCubit({
    required this._authRepository,
    required this._exampleRepository,
  }) : super(const SplashState());

  final AuthRepository _authRepository;
  final ExampleRepository _exampleRepository;

  // Oturumu geri yükler, listeyi beklemeden ister ve hazır işaretler.
  Future<void> init() async {
    await _authRepository.restoreSession();
    if (isClosed) return;
    _exampleRepository.prefetchExamples();
    emit(state.copyWith(isReady: true));
  }

  // Giriş animasyonunu bitti işaretler; açılış ikisi de bitince tamamlanır.
  void finishIntro() => emit(state.copyWith(isIntroFinished: true));
}
