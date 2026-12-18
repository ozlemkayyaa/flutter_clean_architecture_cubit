import 'model/cache_key.dart';
import 'model/cache_model.dart';

abstract interface class ICacheManager {
  Future<void> init();

  Future<void> writeString(CacheKey key, String value);

  Future<void> writeInt(CacheKey key, int value);

  Future<void> writeBool(CacheKey key, {required bool value});

  Future<void> writeModel<T extends CacheModel>(CacheKey key, T value);

  Future<void> writeModels<T extends CacheModel>(CacheKey key, List<T> values);

  String? readString(CacheKey key);

  int? readInt(CacheKey key);

  bool? readBool(CacheKey key);

  T? readModel<T>(
    CacheKey key, {
    required T Function(Map<String, dynamic> map) fromMap,
  });

  List<T>? readModels<T>(
    CacheKey key, {
    required T Function(Map<String, dynamic> map) fromMap,
  });

  /// The only way to delete: there is no clear-all, because the same store
  /// holds entries that must outlive a session (device flags, preferences).
  Future<void> remove(CacheKey key);
}
