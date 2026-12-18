import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../../logger/app_logger.dart';
import 'i_cache_strategy.dart';

final class HiveCacheStrategy implements ICacheStrategy {
  HiveCacheStrategy({this.boxName = defaultBoxName, this._box});

  static const String defaultBoxName = 'app_cache';

  final String boxName;
  Box<dynamic>? _box;

  Box<dynamic> get _requireBox {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError('HiveCacheStrategy.init() must be called before use.');
    }
    return box;
  }

  @override
  Future<void> init() async {
    if (_box?.isOpen ?? false) return;
    await Hive.initFlutter();
    try {
      _box = await Hive.openBox<dynamic>(boxName);
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error(
        'Cache box "$boxName" could not be opened; it is deleted and reopened',
        error: error,
        stackTrace: stackTrace,
      );
      await Hive.deleteBoxFromDisk(boxName);
      _box = await Hive.openBox<dynamic>(boxName);
    }
  }

  @override
  Future<void> writeString(String key, String value) =>
      _requireBox.put(key, value);

  @override
  Future<void> writeInt(String key, int value) => _requireBox.put(key, value);

  @override
  Future<void> writeBool(String key, {required bool value}) =>
      _requireBox.put(key, value);

  @override
  Future<void> writeObject(String key, Object value) =>
      _requireBox.put(key, value);

  @override
  String? readString(String key) => readObject<String>(key);

  @override
  int? readInt(String key) => readObject<int>(key);

  @override
  bool? readBool(String key) => readObject<bool>(key);

  @override
  T? readObject<T>(String key) {
    final value = _requireBox.get(key);
    return value is T ? value : null;
  }

  @override
  Future<void> remove(String key) => _requireBox.delete(key);
}
