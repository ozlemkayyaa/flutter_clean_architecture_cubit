import 'package:app_architecture/core/cache/cache.dart';
import 'package:equatable/equatable.dart';

/// Set [writeFailure] to make every write and delete throw it.
final class FakeCacheStrategy implements ICacheStrategy {
  final Map<String, Object> storage = {};
  Error? writeFailure;

  @override
  Future<void> init() async {}

  @override
  Future<void> writeString(String key, String value) async =>
      _write(key, value);

  @override
  Future<void> writeInt(String key, int value) async => _write(key, value);

  @override
  Future<void> writeBool(String key, {required bool value}) async =>
      _write(key, value);

  @override
  Future<void> writeObject(String key, Object value) async =>
      _write(key, value);

  void _write(String key, Object value) {
    if (writeFailure case final error?) throw error;
    storage[key] = value;
  }

  @override
  String? readString(String key) => readObject<String>(key);

  @override
  int? readInt(String key) => readObject<int>(key);

  @override
  bool? readBool(String key) => readObject<bool>(key);

  @override
  T? readObject<T>(String key) {
    final value = storage[key];
    return value is T ? value : null;
  }

  @override
  Future<void> remove(String key) async {
    if (writeFailure case final error?) throw error;
    storage.remove(key);
  }
}

/// A minimal [CacheModel] for core cache tests, which must not depend on app
/// models: core is copied without lib/app and has no build step.
final class SampleCacheModel extends Equatable implements CacheModel {
  const SampleCacheModel({required this.id, required this.title});

  factory SampleCacheModel.fromMap(Map<String, dynamic> map) =>
      SampleCacheModel(id: map['id'] as int, title: map['title'] as String);

  final int id;
  final String title;

  @override
  Map<String, dynamic> toMap() => {'id': id, 'title': title};

  @override
  List<Object?> get props => [id, title];
}
