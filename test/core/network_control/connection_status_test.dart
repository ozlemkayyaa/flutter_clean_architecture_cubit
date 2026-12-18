import 'package:app_architecture/core/network_control/network_control.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConnectionStatus.fromResults', () {
    test('is offline when there is no interface', () {
      expect(ConnectionStatus.fromResults([]), ConnectionStatus.offline);
      expect(
        ConnectionStatus.fromResults([ConnectivityResult.none]),
        ConnectionStatus.offline,
      );
    });

    test('is online when any interface is available', () {
      expect(
        ConnectionStatus.fromResults([ConnectivityResult.wifi]),
        ConnectionStatus.online,
      );
      expect(
        ConnectionStatus.fromResults([
          ConnectivityResult.none,
          ConnectivityResult.mobile,
        ]),
        ConnectionStatus.online,
      );
    });
  });
}
