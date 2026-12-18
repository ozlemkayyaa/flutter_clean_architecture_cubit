import 'package:app_architecture/app/features/data/datasources/local/example_local_datasource.dart';
import 'package:app_architecture/app/features/data/datasources/remote/example_remote_datasource.dart';
import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:app_architecture/core/result/network_result_mapper.dart';
import 'package:app_architecture/core/result/result.dart';
import 'package:app_architecture/core/session/session_manager.dart';

/// Combines the API with the device cache: a screen shows the last saved list
/// at once ([getCachedExamples]) and reads fall back to it when the request
/// fails (offline included). The cache holds the signed-in user's data, so it
/// is cleared on session reset, and a response that lands after a reset is
/// not written back: it belongs to the previous account.
abstract interface class ExampleRepository implements Resettable {
  List<ExampleModel>? getCachedExamples();

  /// Sends the request before the screen that shows the list opens (splash).
  /// The next [getExamples] returns that response instead of asking again.
  void prefetchExamples();

  Future<DataResult<List<ExampleModel>>> getExamples();

  Future<Result> deleteExample({required int id});
}

class ExampleRepositoryImpl
    with NetworkResultMapper
    implements ExampleRepository {
  ExampleRepositoryImpl({
    required this._remoteDatasource,
    required this._localDatasource,
  });

  final ExampleRemoteDatasource _remoteDatasource;
  final ExampleLocalDatasource _localDatasource;
  int _session = 0;
  Future<DataResult<List<ExampleModel>>>? _prefetchedExamples;

  @override
  List<ExampleModel>? getCachedExamples() => _localDatasource.getExamples();

  @override
  void prefetchExamples() => _prefetchedExamples ??= _fetchExamples();

  @override
  Future<DataResult<List<ExampleModel>>> getExamples() {
    final prefetched = _prefetchedExamples;
    _prefetchedExamples = null;
    return prefetched ?? _fetchExamples();
  }

  Future<DataResult<List<ExampleModel>>> _fetchExamples() async {
    final session = _session;
    final result = toDataResult(
      await _remoteDatasource.getExamples(),
      'getExamples',
    );
    switch (result) {
      case SuccessDataResult<List<ExampleModel>>(:final data):
        if (session == _session) await _localDatasource.saveExamples(data);
        return result;
      case ErrorDataResult<List<ExampleModel>>(
        :final message,
        :final errorCode,
      ):
        return ErrorDataResult<List<ExampleModel>>(
          message: message,
          errorCode: errorCode,
          data: _localDatasource.getExamples(),
        );
    }
  }

  @override
  Future<Result> deleteExample({required int id}) async {
    final session = _session;
    final result = toResult(
      await _remoteDatasource.deleteExample(id: id),
      'deleteExample',
    );
    if (result.success && session == _session) {
      await _localDatasource.removeExample(id: id);
    }
    return result;
  }

  @override
  Future<void> resetSession() {
    _session++;
    _prefetchedExamples = null;
    return _localDatasource.clear();
  }
}
