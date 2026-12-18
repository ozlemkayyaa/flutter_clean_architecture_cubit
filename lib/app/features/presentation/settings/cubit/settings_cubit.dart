import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/features/data/enums/app_theme_mode_enum.dart';
import 'package:app_architecture/app/features/data/models/settings_model.dart';
import 'package:app_architecture/app/features/data/repositories/settings_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:material_ui/material_ui.dart';

part 'settings_cubit.freezed.dart';
part 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({required this._settingsRepository})
    : super(const SettingsState());

  final SettingsRepository _settingsRepository;

  // Kayıtlı ayarları cache'ten okuyup state'e yazar.
  void load() {
    final settings = _settingsRepository.getSettings().data;
    if (settings == null) return;
    emit(state.copyWith(settings: settings));
  }

  // Tema modunu değiştirir; kayıt başarısızsa hata kodunu döner.
  Future<AppErrorCode?> selectThemeMode(AppThemeMode appThemeMode) =>
      _updateSettings(
        state.settings.copyWith(appThemeMode: appThemeMode),
      );

  // Dili değiştirir (null: cihaz dili); kayıt başarısızsa hata kodunu döner.
  Future<AppErrorCode?> selectLanguage(Locale? locale) => _updateSettings(
    state.settings.copyWith(languageTag: locale?.toLanguageTag()),
  );

  // Ayarları hemen uygular ve kaydeder; kayıt başarısızsa hata kodunu döner.
  Future<AppErrorCode?> _updateSettings(SettingsModel settings) async {
    emit(state.copyWith(settings: settings));
    final result = await _settingsRepository.saveSettings(settings);
    return result.success ? null : result.appErrorCode;
  }
}
