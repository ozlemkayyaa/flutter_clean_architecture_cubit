import 'package:app_architecture/app/common/router/blocking_back_button_dispatcher.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('swallows system back while blocked, passes it on otherwise', () async {
    var blocked = true;
    var handled = 0;
    final dispatcher = BlockingBackButtonDispatcher(isBlocked: () => blocked);
    Future<bool> onBack() {
      handled++;
      return SynchronousFuture<bool>(true);
    }

    dispatcher.addCallback(onBack);
    addTearDown(() => dispatcher.removeCallback(onBack));

    expect(await dispatcher.didPopRoute(), true);
    expect(handled, 0);

    blocked = false;
    expect(await dispatcher.didPopRoute(), true);
    expect(handled, 1);
  });
}
