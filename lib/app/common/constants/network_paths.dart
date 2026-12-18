/// The Example paths point at the public JSONPlaceholder demo API
/// (`config/development.json`); replace them with the app's own endpoints.
final class NetworkPaths {
  const NetworkPaths._();

  static const String examples = '/todos';

  static String exampleById(int id) => '/todos/$id';
}
