import 'package:app_architecture/app/features/data/models/settings_model.dart';
import 'package:app_architecture/app/features/data/repositories/settings_repository.dart';
import 'package:app_architecture/core/result/result.dart';

final class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository([this.saved = const SettingsModel()]);

  SettingsModel saved;
  Result saveResult = const SuccessResult();
  int getCalls = 0;

  @override
  DataResult<SettingsModel> getSettings() {
    getCalls++;
    return SuccessDataResult<SettingsModel>(data: saved);
  }

  @override
  Future<Result> saveSettings(SettingsModel settings) async {
    if (saveResult.success) saved = settings;
    return saveResult;
  }
}
