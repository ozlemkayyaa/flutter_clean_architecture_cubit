import 'package:app_architecture/core/cache/cache.dart';

final class AppCacheKeys {
  const AppCacheKeys._();

  static const CacheKey examples = CacheKey('examples');
  static const CacheKey settings = CacheKey('settings');

  /// Device-level: never removed on sign-out, gone only with the app.
  static const CacheKey installMarker = CacheKey('installMarker');
}
