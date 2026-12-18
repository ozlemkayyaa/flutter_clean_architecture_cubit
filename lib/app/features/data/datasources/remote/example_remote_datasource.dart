import 'package:app_architecture/app/common/constants/network_paths.dart';
import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:app_architecture/core/network/network.dart';

abstract interface class ExampleRemoteDatasource {
  Future<NetworkResult<List<ExampleModel>>> getExamples();

  Future<NetworkResult<void>> deleteExample({required int id});
}

class ExampleRemoteDatasourceImpl implements ExampleRemoteDatasource {
  ExampleRemoteDatasourceImpl({required this._networkManager});

  final INetworkManager _networkManager;

  @override
  Future<NetworkResult<List<ExampleModel>>> getExamples() {
    return _networkManager.send(
      NetworkPaths.examples,
      parser: ResponseParser.list(ExampleModel.fromMap),
      method: RequestType.get,
    );
  }

  @override
  Future<NetworkResult<void>> deleteExample({required int id}) {
    return _networkManager.send(
      NetworkPaths.exampleById(id),
      parser: ResponseParser.none,
      method: RequestType.delete,
    );
  }
}
