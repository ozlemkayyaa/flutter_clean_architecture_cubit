import 'package:flutter/foundation.dart' show protected;

import '../logger/app_logger.dart';
import '../network/network_error_model.dart';
import '../network/network_result.dart';
import 'result.dart';

/// The single NetworkResult → Result translation every repository mixes in,
/// so error codes and failure logs stay identical across repositories.
mixin NetworkResultMapper {
  @protected
  DataResult<T> toDataResult<T>(NetworkResult<T> result, String operation) =>
      switch (result) {
        NetworkSuccess<T>(:final data) => SuccessDataResult<T>(data: data),
        NetworkFailure<T>(:final error) => ErrorDataResult<T>(
          message: _logFailure(error, operation),
          errorCode: error.errorCode,
        ),
      };

  @protected
  Result toResult(NetworkResult<Object?> result, String operation) =>
      switch (result) {
        NetworkSuccess<Object?>() => const SuccessResult(),
        NetworkFailure<Object?>(:final error) => ErrorResult(
          message: _logFailure(error, operation),
          errorCode: error.errorCode,
        ),
      };

  String _logFailure(NetworkErrorModel error, String operation) {
    final message = error.message ?? NetworkErrorModel.unknownMessage;
    AppLogger.instance.warning(
      '$runtimeType.$operation failed '
      '(${error.statusCode ?? '-'} ${error.errorCode ?? '-'}): $message',
    );
    return message;
  }
}
