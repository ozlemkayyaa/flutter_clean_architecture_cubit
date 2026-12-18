import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Keeps every route in place while navigation is blocked. Android's
/// predictive back gesture never reaches `didPopRoute`: the route's own
/// detector takes it after asking the route whether it may pop, so each route
/// gets an entry that answers no.
final class BlockingPopObserver extends NavigatorObserver {
  BlockingPopObserver({required bool Function() isBlocked})
    : _entry = _BlockingPopEntry(isBlocked);

  final _BlockingPopEntry _entry;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _register(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _register(newRoute);

  void _register(Route<dynamic>? route) {
    if (route is ModalRoute) route.registerPopEntry(_entry);
  }
}

/// The route reads [value] when a back gesture starts, so nothing listens.
final class _BlockingPopEntry extends PopEntry<Object?>
    implements ValueListenable<bool> {
  _BlockingPopEntry(this._isBlocked);

  final bool Function() _isBlocked;

  @override
  ValueListenable<bool> get canPopNotifier => this;

  @override
  bool get value => !_isBlocked();

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}
