import 'dart:async';

import 'package:app_architecture/core/network_control/network_control.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'no_network_cubit.freezed.dart';
part 'no_network_state.dart';

class NoNetworkCubit extends Cubit<NoNetworkState> {
  NoNetworkCubit({required this._networkControl})
    : super(const NoNetworkState());

  final INetworkControl _networkControl;
  StreamSubscription<ConnectionStatus>? _subscription;

  // Bağlantı değişimlerini bir kez dinlemeye başlar ve ilk durumu okur.
  Future<void> startMonitoring() async {
    if (_subscription != null) return;
    _subscription = _networkControl.onStatusChange.listen(_onStatusChanged);
    await checkConnection();
  }

  // Bağlantıyı manuel olarak yeniden kontrol eder.
  Future<void> checkConnection() async =>
      _onStatusChanged(await _networkControl.checkConnection());

  // Yeni bağlantı durumunu state'e yazar.
  void _onStatusChanged(ConnectionStatus status) {
    if (isClosed) return;
    emit(state.copyWith(status: status));
  }

  // Cubit kapanırken bağlantı dinleyicisini serbest bırakır.
  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
