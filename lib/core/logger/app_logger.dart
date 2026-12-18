import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

enum LogLevel {
  debug(500),
  info(800),
  warning(900),
  error(1000);

  LogLevel(this.value);

  final int value;
}

final class AppLogger {
  AppLogger._();

  static final AppLogger instance = AppLogger._();

  static const String _name = 'App';

  final LogLevel _minLevel = kReleaseMode ? LogLevel.warning : LogLevel.debug;

  void debug(String message) => _log(LogLevel.debug, message);

  void info(String message) => _log(LogLevel.info, message);

  void warning(String message, {Object? error}) =>
      _log(LogLevel.warning, message, error: error);

  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      _log(LogLevel.error, message, error: error, stackTrace: stackTrace);

  void _log(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (level.value < _minLevel.value) return;
    developer.log(
      '[${level.name.toUpperCase()}] $message',
      name: _name,
      level: level.value,
      time: DateTime.now(),
      error: error,
      stackTrace: stackTrace,
    );
  }
}
