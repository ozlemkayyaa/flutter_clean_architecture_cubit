import 'package:app_architecture/app/common/constants/cache_keys.dart';
import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:app_architecture/core/cache/cache.dart';
import 'package:app_architecture/core/logger/app_logger.dart';
import 'package:app_architecture/core/result/result.dart';

abstract interface class ExampleLocalDatasource {
  List<ExampleModel>? getExamples();

  Future<Result> saveExamples(List<ExampleModel> examples);

  Future<Result> removeExample({required int id});

  Future<Result> clear();
}

class ExampleLocalDatasourceImpl implements ExampleLocalDatasource {
  ExampleLocalDatasourceImpl({required this._cacheManager});

  final ICacheManager _cacheManager;

  @override
  List<ExampleModel>? getExamples() => _cacheManager.readModels(
    AppCacheKeys.examples,
    fromMap: ExampleModel.fromMap,
  );

  @override
  Future<Result> saveExamples(List<ExampleModel> examples) => _guard(
    'saveExamples',
    () => _cacheManager.writeModels(AppCacheKeys.examples, examples),
  );

  @override
  Future<Result> removeExample({required int id}) async {
    final examples = getExamples();
    if (examples == null) return const SuccessResult();
    return await saveExamples(
      examples.where((example) => example.id != id).toList(),
    );
  }

  @override
  Future<Result> clear() =>
      _guard('clear', () => _cacheManager.remove(AppCacheKeys.examples));

  Future<Result> _guard(String operation, Future<void> Function() write) async {
    try {
      await write();
      return const SuccessResult();
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error(
        'ExampleLocalDatasource.$operation failed',
        error: error,
        stackTrace: stackTrace,
      );
      return ErrorResult(errorCode: AppErrorCode.cacheWrite.value);
    }
  }
}
