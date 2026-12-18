import 'dart:async';

/// Cancels every request it was passed to. A cancelled request ends as a
/// failure with `NetworkErrorCodes.cancelled`; the caller that cancelled it
/// drops that result instead of showing it.
final class NetworkCancelToken {
  final Completer<void> _completer = Completer<void>();

  bool get isCancelled => _completer.isCompleted;

  Future<void> get whenCancelled => _completer.future;

  void cancel() {
    if (!_completer.isCompleted) _completer.complete();
  }
}
