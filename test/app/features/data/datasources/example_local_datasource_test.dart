import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/features/data/datasources/local/example_local_datasource.dart';
import 'package:app_architecture/core/cache/cache.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/example_fakes.dart';
import '../../../../support/fake_cache_strategy.dart';

void main() {
  late FakeCacheStrategy strategy;
  late ExampleLocalDatasource datasource;

  setUp(() {
    strategy = FakeCacheStrategy();
    datasource = ExampleLocalDatasourceImpl(
      cacheManager: CacheManager(strategy: strategy),
    );
  });

  group('ExampleLocalDatasource', () {
    test('returns null until a list is saved, then the saved list', () async {
      expect(datasource.getExamples(), isNull);

      final result = await datasource.saveExamples([example(), example(id: 2)]);

      expect(result.success, true);
      expect(datasource.getExamples(), [example(), example(id: 2)]);
    });

    test('removeExample drops only that item', () async {
      await datasource.saveExamples([example(), example(id: 2)]);

      await datasource.removeExample(id: 1);

      expect(datasource.getExamples(), [example(id: 2)]);
    });

    test('removeExample with nothing cached writes nothing', () async {
      final result = await datasource.removeExample(id: 1);

      expect(result.success, true);
      expect(strategy.storage, isEmpty);
    });

    test('clear removes the saved list', () async {
      await datasource.saveExamples([example()]);

      await datasource.clear();

      expect(datasource.getExamples(), isNull);
    });

    test('a failed write returns the cache write error code', () async {
      strategy.writeFailure = StateError('disk full');

      final result = await datasource.saveExamples([example()]);

      expect(result.success, false);
      expect(result.errorCode, AppErrorCode.cacheWrite.value);
    });
  });
}
