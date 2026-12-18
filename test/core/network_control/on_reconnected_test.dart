import 'dart:async';

import 'package:app_architecture/core/network_control/network_control.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/network_fakes.dart';

void main() {
  late FakeNetworkControl networkControl;
  late StreamSubscription<void> subscription;
  late int reconnections;

  Future<void> listen() async {
    subscription = networkControl.onReconnected.listen((_) => reconnections++);
    await pumpEventQueue();
  }

  Future<void> emit(ConnectionStatus status) async {
    networkControl.emit(status);
    await pumpEventQueue();
  }

  setUp(() {
    networkControl = FakeNetworkControl();
    reconnections = 0;
  });

  tearDown(() async {
    await subscription.cancel();
    await networkControl.dispose();
  });

  group('INetworkControl.onReconnected', () {
    test(
      'an app that opens offline is told when the connection arrives',
      () async {
        networkControl.status = ConnectionStatus.offline;
        await listen();

        await emit(ConnectionStatus.online);

        expect(reconnections, 1);
      },
    );

    test('an online status that repeats is not a reconnection', () async {
      await listen();

      await emit(ConnectionStatus.online);

      expect(reconnections, 0);
    });

    test('a failed status read leaves the stream working', () async {
      networkControl.checkFailure = StateError('no plugin');
      await listen();

      await emit(ConnectionStatus.offline);
      await emit(ConnectionStatus.online);

      expect(reconnections, 1);
    });

    test('every return from offline counts', () async {
      await listen();

      await emit(ConnectionStatus.offline);
      await emit(ConnectionStatus.online);
      await emit(ConnectionStatus.offline);
      await emit(ConnectionStatus.online);

      expect(reconnections, 2);
    });
  });
}
