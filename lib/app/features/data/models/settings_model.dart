import 'package:app_architecture/app/features/data/enums/app_theme_mode_enum.dart';
import 'package:app_architecture/core/cache/cache.dart';
import 'package:app_architecture/core/network/api_value.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'settings_model.freezed.dart';

@freezed
abstract class SettingsModel with _$SettingsModel implements CacheModel {
  const factory SettingsModel({
    @Default(AppThemeMode.system) AppThemeMode appThemeMode,
    String? languageTag,
  }) = _SettingsModel;

  const SettingsModel._();

  factory SettingsModel.fromMap(Map<String, dynamic> map) => SettingsModel(
    appThemeMode:
        AppThemeMode.fromValue(ApiValue.stringOf(map['appThemeMode'])) ??
        AppThemeMode.system,
    languageTag: ApiValue.stringOf(map['languageTag']),
  );

  @override
  Map<String, dynamic> toMap() => {
    'appThemeMode': appThemeMode.value,
    'languageTag': languageTag,
  };
}
