import 'package:app_architecture/app/common/functions/app_functions.dart';
import 'package:app_architecture/app/main_app.dart';
import 'package:app_architecture/app/main_error_app.dart';
import 'package:app_architecture/core/logger/app_logger.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  try {
    await AppFunctions.instance.init();
  } on Object catch (error, stackTrace) {
    AppLogger.instance.error(
      'App start failed',
      error: error,
      stackTrace: stackTrace,
    );
    runApp(const MainErrorApp());
    return;
  }
  runApp(const MainApp());
}
