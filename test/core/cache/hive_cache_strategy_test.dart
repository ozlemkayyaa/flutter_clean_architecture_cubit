import 'dart:io';

import 'package:app_architecture/core/cache/cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../../support/fake_cache_strategy.dart';

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late HiveCacheStrategy strategy;

  setUp(() async {
    await Hive.close();
    directory = await Directory.systemTemp.createTemp('hive_cache_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('test_box');
    strategy = HiveCacheStrategy(box: box);
    await strategy.init();
  });

  tearDown(() async {
    await box.deleteFromDisk();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  group('HiveCacheStrategy', () {
    test('writes and reads primitives', () async {
      await strategy.writeString('string', 'value');
      await strategy.writeInt('int', 1);
      await strategy.writeBool('bool', value: true);

      expect(strategy.readString('string'), 'value');
      expect(strategy.readInt('int'), 1);
      expect(strategy.readBool('bool'), true);
    });

    test('returns null when the stored type does not match', () async {
      await strategy.writeInt('key', 1);
      expect(strategy.readString('key'), isNull);
    });

    test('remove deletes one entry and keeps the others', () async {
      await strategy.writeString('a', 'a');
      await strategy.writeString('b', 'b');

      await strategy.remove('a');

      expect(strategy.readString('a'), isNull);
      expect(strategy.readString('b'), 'b');
    });

    test(
      'stores models as maps without adapters through CacheManager',
      () async {
        final cacheManager = CacheManager(strategy: strategy);
        const key = CacheKey('samples');
        const samples = [
          SampleCacheModel(id: 1, title: 'First'),
          SampleCacheModel(id: 2, title: 'Second'),
        ];

        await cacheManager.writeModels(key, samples);

        expect(
          cacheManager.readModels(key, fromMap: SampleCacheModel.fromMap),
          samples,
        );
      },
    );

    test('throws a StateError when used before init', () {
      final uninitialized = HiveCacheStrategy();
      expect(() => uninitialized.readString('key'), throwsStateError);
    });
  });
}
