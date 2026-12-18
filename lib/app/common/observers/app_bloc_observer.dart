import 'package:app_architecture/core/logger/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class AppBlocObserver extends BlocObserver {
  static const int _maxStateLogLength = 300;

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    AppLogger.instance.debug('${bloc.runtimeType} created');
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    // Describing a state walks all of it (a whole list), so only debug
    // builds pay for it.
    if (!kDebugMode) return;
    AppLogger.instance.debug(
      '${bloc.runtimeType} → ${_describe(change.nextState)}',
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    AppLogger.instance.error(
      '${bloc.runtimeType} failed',
      error: error,
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    super.onClose(bloc);
    AppLogger.instance.debug('${bloc.runtimeType} closed');
  }

  String _describe(Object? state) {
    final text = '$state';
    if (text.length <= _maxStateLogLength) return text;
    return '${text.substring(0, _maxStateLogLength)}…';
  }
}
