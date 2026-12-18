import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../logger/app_logger.dart';

enum ConnectionStatus {
  online,
  offline;

  bool get isOnline => this == ConnectionStatus.online;

  static ConnectionStatus fromResults(List<ConnectivityResult> results) {
    final isOffline =
        results.isEmpty ||
        results.every((result) => result == ConnectivityResult.none);
    return isOffline ? ConnectionStatus.offline : ConnectionStatus.online;
  }
}

abstract interface class INetworkControl {
  Future<ConnectionStatus> checkConnection();

  Stream<ConnectionStatus> get onStatusChange;
}

extension NetworkControlReconnection on INetworkControl {
  /// Emits each time the connection comes back after being offline. The
  /// starting point is read with [checkConnection], so an app that opens
  /// offline is told when the connection arrives.
  Stream<void> get onReconnected => Stream.multi((controller) {
    ConnectionStatus? last;
    final subscription = onStatusChange.listen(
      (status) {
        final reconnected = last == ConnectionStatus.offline && status.isOnline;
        last = status;
        if (reconnected) controller.add(null);
      },
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.onCancel = subscription.cancel;
    unawaited(
      checkConnection().then<void>(
        (status) => last ??= status,
        onError: (Object error) => AppLogger.instance.warning(
          'Connection status could not be read',
          error: error,
        ),
      ),
    );
  });
}

final class NetworkControl implements INetworkControl {
  NetworkControl({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<ConnectionStatus> checkConnection() async =>
      ConnectionStatus.fromResults(await _connectivity.checkConnectivity());

  @override
  Stream<ConnectionStatus> get onStatusChange => _connectivity
      .onConnectivityChanged
      .map(ConnectionStatus.fromResults)
      .distinct();
}
