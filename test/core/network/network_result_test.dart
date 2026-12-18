import 'package:app_architecture/core/network/network_error_model.dart';
import 'package:app_architecture/core/network/network_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NetworkResult', () {
    test('fold returns onSuccess branch for NetworkSuccess', () {
      const NetworkResult<int> result = NetworkSuccess(42);
      final value = result.fold(
        onSuccess: (data) => 'data:$data',
        onError: (error) => 'error:${error.message}',
      );
      expect(result.isSuccess, true);
      expect(value, 'data:42');
    });

    test('fold returns onError branch for NetworkFailure', () {
      const NetworkResult<int> result = NetworkFailure(
        NetworkErrorModel(message: 'timeout', statusCode: 408),
      );
      final value = result.fold(
        onSuccess: (data) => 'data:$data',
        onError: (error) => 'error:${error.message}',
      );
      expect(result.isSuccess, false);
      expect(value, 'error:timeout');
    });
  });
}
