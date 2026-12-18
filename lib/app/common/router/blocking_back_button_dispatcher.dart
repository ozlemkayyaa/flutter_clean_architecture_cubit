import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Swallows the Android system back while [isBlocked] is true. The blocking
/// loader's barrier stops touches, not the back button; without this the
/// route under a running request pops and the code after the await runs
/// against a disposed screen.
final class BlockingBackButtonDispatcher extends RootBackButtonDispatcher {
  BlockingBackButtonDispatcher({required this.isBlocked});

  final bool Function() isBlocked;

  @override
  Future<bool> didPopRoute() =>
      isBlocked() ? SynchronousFuture<bool>(true) : super.didPopRoute();
}
