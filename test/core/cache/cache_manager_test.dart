import 'package:app_architecture/core/cache/cache.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_cache_strategy.dart';

final class FakeModel implements CacheModel {
  const FakeModel({required this.name, required this.tags});

  factory FakeModel.fromMap(Map<String, dynamic> map) => FakeModel(
    name: map['name'] as String,
    tags: (map['meta'] as Map<String, dynamic>)['tags'] as List<dynamic>,
  );

  final String name;
  final List<dynamic> tags;

  @override
  Map<String, dynamic> toMap() => {
    'name': name,
    'meta': {'tags': tags},
  };
}

void main() {
  const key = CacheKey('fake');
  late FakeCacheStrategy strategy;
  late CacheManager cacheManager;

  setUp(() {
    strategy = FakeCacheStrategy();
    cacheManager = CacheManager(strategy: strategy);
  });

  group('CacheManager', () {
    test('writes and reads primitives by CacheKey name', () async {
      await cacheManager.writeString(key, 'value');
      expect(cacheManager.readString(key), 'value');
      expect(strategy.storage['fake'], 'value');

      await cacheManager.writeBool(key, value: true);
      expect(cacheManager.readBool(key), true);
      expect(cacheManager.readString(key), isNull);
    });

    test('round-trips a model through toMap / fromMap', () async {
      await cacheManager.writeModel(
        key,
        const FakeModel(name: 'a', tags: ['x']),
      );
      final model = cacheManager.readModel(key, fromMap: FakeModel.fromMap);
      expect(model?.name, 'a');
      expect(model?.tags, ['x']);
    });

    test('round-trips a list of models', () async {
      await cacheManager.writeModels(key, const [
        FakeModel(name: 'a', tags: []),
        FakeModel(name: 'b', tags: []),
      ]);
      final models = cacheManager.readModels(key, fromMap: FakeModel.fromMap);
      expect(models?.map((m) => m.name), ['a', 'b']);
    });

    test('normalizes nested Map<dynamic, dynamic> like Hive returns', () async {
      strategy.storage['fake'] = <dynamic, dynamic>{
        'name': 'hive',
        'meta': <dynamic, dynamic>{
          'tags': <dynamic>['y'],
        },
      };
      final model = cacheManager.readModel(key, fromMap: FakeModel.fromMap);
      expect(model?.name, 'hive');
      expect(model?.tags, ['y']);
    });

    test('returns null instead of throwing when stored data is corrupt', () {
      strategy.storage['fake'] = <dynamic, dynamic>{'unexpected': 1};
      expect(cacheManager.readModel(key, fromMap: FakeModel.fromMap), isNull);
      expect(cacheManager.readModels(key, fromMap: FakeModel.fromMap), isNull);
    });

    test('one entry that no longer decodes drops only that entry', () {
      strategy.storage['fake'] = <dynamic>[
        <dynamic, dynamic>{
          'name': 'a',
          'meta': <dynamic, dynamic>{'tags': <dynamic>[]},
        },
        <dynamic, dynamic>{'unexpected': 1},
        'not a map',
        <dynamic, dynamic>{
          'name': 'b',
          'meta': <dynamic, dynamic>{'tags': <dynamic>[]},
        },
      ];

      final models = cacheManager.readModels(key, fromMap: FakeModel.fromMap);

      expect(models?.map((m) => m.name), ['a', 'b']);
    });

    test('returns null for a missing key', () {
      expect(cacheManager.readModel(key, fromMap: FakeModel.fromMap), isNull);
      expect(cacheManager.readModels(key, fromMap: FakeModel.fromMap), isNull);
    });

    test('remove deletes one entry and keeps the others', () async {
      const other = CacheKey('other');
      await cacheManager.writeInt(key, 1);
      await cacheManager.writeInt(other, 2);

      await cacheManager.remove(key);

      expect(cacheManager.readInt(key), isNull);
      expect(cacheManager.readInt(other), 2);
    });
  });
}
