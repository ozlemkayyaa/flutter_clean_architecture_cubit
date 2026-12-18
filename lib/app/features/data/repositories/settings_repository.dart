import 'package:app_architecture/app/common/constants/cache_keys.dart';
import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/features/data/models/settings_model.dart';
import 'package:app_architecture/core/cache/cache.dart';
import 'package:app_architecture/core/logger/app_logger.dart';
import 'package:app_architecture/core/result/result.dart';

/// Device-level preferences: they survive sign-out, so this repository is not
/// a session reset participant.
abstract interface class SettingsRepository {
  DataResult<SettingsModel> getSettings();

  Future<Result> saveSettings(SettingsModel settings);
}

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl({required this._cacheManager});

  final ICacheManager _cacheManager;

  @override
  DataResult<SettingsModel> getSettings() => SuccessDataResult<SettingsModel>(
    data:
        _cacheManager.readModel(
          AppCacheKeys.settings,
          fromMap: SettingsModel.fromMap,
        ) ??
        const SettingsModel(),
  );

  @override
  Future<Result> saveSettings(SettingsModel settings) async {
    try {
      await _cacheManager.writeModel(AppCacheKeys.settings, settings);
      return const SuccessResult();
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error(
        'Settings could not be cached',
        error: error,
        stackTrace: stackTrace,
      );
      return ErrorResult(errorCode: AppErrorCode.cacheWrite.value);
    }
  }
}
