import 'package:flutter/widgets.dart';

final class KeyboardDismissObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      FocusManager.instance.primaryFocus?.unfocus();
}
