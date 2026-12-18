/// Values come from `--dart-define-from-file=config/<env>.json` and are
/// compiled into the binary: public configuration only, never secrets.
final class AppConfig {
  AppConfig._();

  /// Empty until the app has a backend: requests then fail and the screens
  /// show their error state. Set it in `config/<env>.json`.
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');
}
