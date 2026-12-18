import 'package:app_architecture/app/common/gen/app_localizations.dart';
import 'package:app_architecture/core/network/network.dart';
import 'package:app_architecture/core/result/result.dart';

/// Catalog of error codes the app knows: the ones the network layer produces,
/// the backend's, and local ones. Cubits keep the code; the view turns it into
/// copy with [AppErrorCodeX.message], never the backend's raw `message`, which
/// stays in the logs.
enum AppErrorCode {
  network(NetworkErrorCodes.connection),
  timeout(NetworkErrorCodes.timeout),
  parse(NetworkErrorCodes.parse),
  noBaseUrl(NetworkErrorCodes.noBaseUrl),
  cacheWrite('CACHE_WRITE_ERROR'),
  unauthorized(NetworkErrorCodes.unauthorized),
  notFound(NetworkErrorCodes.notFound),
  server(NetworkErrorCodes.server),
  unknown('UNKNOWN');

  AppErrorCode(this.value);

  final String value;

  static AppErrorCode? fromValue(String? value) {
    for (final code in AppErrorCode.values) {
      if (code.value == value) return code;
    }
    return null;
  }
}

extension AppErrorCodeX on AppErrorCode {
  String message(AppLocalizations l10n) => switch (this) {
    AppErrorCode.network => l10n.noInternetConnection,
    AppErrorCode.timeout => l10n.requestTimedOut,
    AppErrorCode.unauthorized => l10n.sessionExpired,
    AppErrorCode.notFound => l10n.notFound,
    AppErrorCode.server => l10n.serverError,
    AppErrorCode.cacheWrite => l10n.cacheWriteError,
    AppErrorCode.noBaseUrl => l10n.serverNotConfigured,
    AppErrorCode.parse || AppErrorCode.unknown => l10n.unknownError,
  };
}

extension ResultAppErrorCodeX on Result {
  AppErrorCode get appErrorCode =>
      AppErrorCode.fromValue(errorCode) ?? AppErrorCode.unknown;
}
