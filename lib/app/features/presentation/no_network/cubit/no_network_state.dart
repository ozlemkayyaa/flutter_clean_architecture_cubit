part of 'no_network_cubit.dart';

@freezed
abstract class NoNetworkState with _$NoNetworkState {
  const factory NoNetworkState({
    @Default(ConnectionStatus.online) ConnectionStatus status,
  }) = _NoNetworkState;

  const NoNetworkState._();

  bool get isOnline => status.isOnline;
}
