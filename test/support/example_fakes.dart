import 'dart:async';

import 'package:app_architecture/app/features/data/datasources/local/example_local_datasource.dart';
import 'package:app_architecture/app/features/data/datasources/remote/example_remote_datasource.dart';
import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:app_architecture/app/features/data/repositories/example_repository.dart';
import 'package:app_architecture/core/network/network.dart';
import 'package:app_architecture/core/result/result.dart';

ExampleModel example({int id = 1, String title = 'Example'}) =>
    ExampleModel(id: id, title: title);

/// Shared by every test that needs an [ExampleRepository]. Set
/// [examplesResult] / [deleteResult], or [holdRequests] to control when
/// `getExamples` completes through [pendingExamples].
final class FakeExampleRepository implements ExampleRepository {
  DataResult<List<ExampleModel>> examplesResult =
      const SuccessDataResult<List<ExampleModel>>(data: []);
  Result deleteResult = const SuccessResult();
  List<ExampleModel>? cachedExamples;
  final List<Completer<DataResult<List<ExampleModel>>>> pendingExamples = [];
  bool holdRequests = false;
  int getExamplesCalls = 0;
  int prefetchCalls = 0;
  int resetCalls = 0;
  final List<int> deletedIds = [];

  @override
  List<ExampleModel>? getCachedExamples() => cachedExamples;

  @override
  void prefetchExamples() => prefetchCalls++;

  @override
  Future<DataResult<List<ExampleModel>>> getExamples() {
    getExamplesCalls++;
    if (!holdRequests) return Future.syncValue(examplesResult);
    final completer = Completer<DataResult<List<ExampleModel>>>();
    pendingExamples.add(completer);
    return completer.future;
  }

  @override
  Future<Result> deleteExample({required int id}) async {
    deletedIds.add(id);
    return deleteResult;
  }

  @override
  Future<void> resetSession() async => resetCalls++;
}

/// Set [holdRequests] to complete `getExamples` later through
/// [pendingExamples].
final class FakeExampleRemoteDatasource implements ExampleRemoteDatasource {
  NetworkResult<List<ExampleModel>> examplesResult = const NetworkSuccess([]);
  NetworkResult<void> deleteResult = const NetworkSuccess<void>(null);
  final List<Completer<NetworkResult<List<ExampleModel>>>> pendingExamples = [];
  bool holdRequests = false;

  @override
  Future<NetworkResult<List<ExampleModel>>> getExamples() {
    if (!holdRequests) return Future.syncValue(examplesResult);
    final completer = Completer<NetworkResult<List<ExampleModel>>>();
    pendingExamples.add(completer);
    return completer.future;
  }

  @override
  Future<NetworkResult<void>> deleteExample({required int id}) async =>
      deleteResult;
}

final class FakeExampleLocalDatasource implements ExampleLocalDatasource {
  List<ExampleModel>? examples;

  @override
  List<ExampleModel>? getExamples() => examples;

  @override
  Future<Result> saveExamples(List<ExampleModel> examples) async {
    this.examples = examples;
    return const SuccessResult();
  }

  @override
  Future<Result> removeExample({required int id}) async {
    examples = examples?.where((example) => example.id != id).toList();
    return const SuccessResult();
  }

  @override
  Future<Result> clear() async {
    examples = null;
    return const SuccessResult();
  }
}
