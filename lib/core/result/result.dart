sealed class Result {
  const Result({this.message, this.errorCode});

  final String? message;

  /// Machine-readable code from the backend or the network layer; the UI maps
  /// it to its own copy instead of showing [message].
  final String? errorCode;

  bool get success => switch (this) {
    SuccessResult() || SuccessDataResult() => true,
    ErrorResult() || ErrorDataResult() => false,
  };
}

final class SuccessResult extends Result {
  const SuccessResult({super.message});
}

final class ErrorResult extends Result {
  const ErrorResult({super.message, super.errorCode});
}

sealed class DataResult<T> extends Result {
  const DataResult({super.message, super.errorCode});

  T? get data;
}

final class SuccessDataResult<T> extends DataResult<T> {
  const SuccessDataResult({required this.data, super.message});

  @override
  final T data;
}

/// [data] is optional on purpose: a repository with an offline fallback
/// returns the failure together with the last cached value.
final class ErrorDataResult<T> extends DataResult<T> {
  const ErrorDataResult({super.message, super.errorCode, this.data});

  @override
  final T? data;
}
