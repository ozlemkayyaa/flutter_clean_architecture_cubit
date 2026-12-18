import 'package:app_architecture/app/features/presentation/no_network/cubit/no_network_cubit.dart';
import 'package:app_architecture/core/network_control/network_control.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/network_fakes.dart';

void main() {
  late FakeNetworkControl networkControl;
  late NoNetworkCubit cubit;

  setUp(() {
    networkControl = FakeNetworkControl();
    cubit = NoNetworkCubit(networkControl: networkControl);
  });

  tearDown(() async {
    await cubit.close();
    await networkControl.dispose();
  });

  group('NoNetworkCubit', () {
    test('the constructor does not touch connectivity', () {
      expect(networkControl.checkCalls, 0);
    });

    test('startMonitoring reads the current status once', () async {
      networkControl.status = ConnectionStatus.offline;

      await cubit.startMonitoring();
      await cubit.startMonitoring();

      expect(cubit.state.isOnline, false);
      expect(networkControl.checkCalls, 1);
    });

    test('follows connectivity changes', () async {
      await cubit.startMonitoring();

      networkControl.emit(ConnectionStatus.offline);
      await pumpEventQueue();
      expect(cubit.state.isOnline, false);

      networkControl.emit(ConnectionStatus.online);
      await pumpEventQueue();
      expect(cubit.state.isOnline, true);
    });
  });
}
