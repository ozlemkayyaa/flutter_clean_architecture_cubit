import '../logger/app_logger.dart';
import 'i_cache_manager.dart';
import 'model/cache_key.dart';
import 'model/cache_model.dart';
import 'strategy/i_cache_strategy.dart';

final class CacheManager implements ICacheManager {
  CacheManager({required this._strategy});

  final ICacheStrategy _strategy;

  @override
  Future<void> init() => _strategy.init();

  @override
  Future<void> writeString(CacheKey key, String value) =>
      _strategy.writeString(key.name, value);

  @override
  Future<void> writeInt(CacheKey key, int value) =>
      _strategy.writeInt(key.name, value);

  @override
  Future<void> writeBool(CacheKey key, {required bool value}) =>
      _strategy.writeBool(key.name, value: value);

  @override
  Future<void> writeModel<T extends CacheModel>(CacheKey key, T value) =>
      _strategy.writeObject(key.name, value.toMap());

  @override
  Future<void> writeModels<T extends CacheModel>(
    CacheKey key,
    List<T> values,
  ) => _strategy.writeObject(
    key.name,
    values.map((value) => value.toMap()).toList(),
  );

  @override
  String? readString(CacheKey key) => _strategy.readString(key.name);

  @override
  int? readInt(CacheKey key) => _strategy.readInt(key.name);

  @override
  bool? readBool(CacheKey key) => _strategy.readBool(key.name);

  @override
  T? readModel<T>(
    CacheKey key, {
    required T Function(Map<String, dynamic> map) fromMap,
  }) {
    final raw = _strategy.readObject<Map<dynamic, dynamic>>(key.name);
    if (raw == null) return null;
    try {
      return fromMap(_normalizeMap(raw));
    } on Object catch (error) {
      AppLogger.instance.warning(
        'Cache "$key" could not be read',
        error: error,
      );
      return null;
    }
  }

  /// One entry that no longer decodes (a model changed between app versions)
  /// is dropped and logged; the rest of the list is still returned.
  @override
  List<T>? readModels<T>(
    CacheKey key, {
    required T Function(Map<String, dynamic> map) fromMap,
  }) {
    final raw = _strategy.readObject<List<dynamic>>(key.name);
    if (raw == null) return null;
    final models = <T>[];
    var skipped = 0;
    for (final item in raw) {
      if (item is! Map<dynamic, dynamic>) {
        skipped++;
        continue;
      }
      try {
        models.add(fromMap(_normalizeMap(item)));
      } on Object {
        skipped++;
      }
    }
    if (skipped > 0) {
      AppLogger.instance.warning('Cache "$key": $skipped item(s) skipped');
    }
    return models;
  }

  @override
  Future<void> remove(CacheKey key) => _strategy.remove(key.name);

  Map<String, dynamic> _normalizeMap(Map<dynamic, dynamic> raw) => raw.map(
    (key, value) => MapEntry(key.toString(), _normalizeValue(value)),
  );

  Object? _normalizeValue(Object? value) => switch (value) {
    final Map<dynamic, dynamic> map => _normalizeMap(map),
    final List<dynamic> list => list.map(_normalizeValue).toList(),
    _ => value,
  };
}
