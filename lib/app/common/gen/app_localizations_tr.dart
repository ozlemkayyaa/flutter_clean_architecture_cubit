// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'App Architecture';

  @override
  String get languageName => 'Türkçe';

  @override
  String get homeTitle => 'Ana sayfa';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsLanguage => 'Dil';

  @override
  String get settingsLicenses => 'Lisanslar';

  @override
  String get themeModeSystem => 'Sistem';

  @override
  String get themeModeLight => 'Açık';

  @override
  String get themeModeDark => 'Koyu';

  @override
  String get languageSystem => 'Cihaz dili';

  @override
  String get examplesEmpty => 'Henüz bir şey yok';

  @override
  String get showingCachedData => 'Yenilenemedi. Kayıtlı veriler gösteriliyor.';

  @override
  String get noInternetConnection => 'İnternet bağlantısı yok';

  @override
  String get requestTimedOut => 'İstek zaman aşımına uğradı';

  @override
  String get serverNotConfigured => 'Henüz bir sunucu adresi ayarlanmadı';

  @override
  String get serverError => 'Sunucu isteği işleyemedi';

  @override
  String get notFound => 'İstenen öğe bulunamadı';

  @override
  String get sessionExpired => 'Oturumunun süresi doldu';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get delete => 'Sil';

  @override
  String get deleteConfirmTitle => 'Bu öğe silinsin mi?';

  @override
  String get cacheWriteError => 'Değişiklikler bu cihaza kaydedilemedi';

  @override
  String get unknownError => 'Bir şeyler ters gitti';

  @override
  String get startupError =>
      'Uygulama başlatılamadı. Lütfen kapatıp yeniden aç.';
}
