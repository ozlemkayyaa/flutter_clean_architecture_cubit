import 'network_error_model.dart';

sealed class NetworkResult<T> {
  const NetworkResult();

  bool get isSuccess => this is NetworkSuccess<T>;

  B fold<B>({
    required B Function(T data) onSuccess,
    required B Function(NetworkErrorModel error) onError,
  }) => switch (this) {
    NetworkSuccess<T>(:final data) => onSuccess(data),
    NetworkFailure<T>(:final error) => onError(error),
  };
}

final class NetworkSuccess<T> extends NetworkResult<T> {
  const NetworkSuccess(this.data);

  final T data;
}

final class NetworkFailure<T> extends NetworkResult<T> {
  const NetworkFailure(this.error);

  final NetworkErrorModel error;
}
