import 'dart:async';

import '../logger/app_logger.dart';

/// Implemented by every app-lifetime object that holds per-user data
/// (singleton cubits, repositories with caches). Route-scoped cubits are not
/// participants: their `close()` is their cleanup.
abstract interface class Resettable {
  /// Restores the initial state, cancels timers and drops in-flight
  /// single-flight futures. Does not start a new load.
  FutureOr<void> resetSession();
}

final class SessionManager {
  /// The participants are resolved at reset time, so registrations stay lazy.
  SessionManager(this._resolveParticipants);

  final List<Resettable> Function() _resolveParticipants;

  /// Each participant is isolated: one failing reset must not leave the rest
  /// holding the previous account's data.
  Future<void> resetAll() async {
    for (final participant in _resolveParticipants()) {
      try {
        await participant.resetSession();
      } on Object catch (error, stackTrace) {
        AppLogger.instance.error(
          '${participant.runtimeType}.resetSession failed',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }
}
