// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'App Architecture';

  @override
  String get languageName => 'English';

  @override
  String get homeTitle => 'Home';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLicenses => 'Licenses';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get languageSystem => 'Device language';

  @override
  String get examplesEmpty => 'Nothing here yet';

  @override
  String get showingCachedData => 'Couldn\'t refresh. Showing saved data.';

  @override
  String get noInternetConnection => 'No internet connection';

  @override
  String get requestTimedOut => 'The request timed out';

  @override
  String get serverNotConfigured => 'No server address is set yet';

  @override
  String get serverError => 'The server could not handle the request';

  @override
  String get notFound => 'The requested item was not found';

  @override
  String get sessionExpired => 'Your session has expired';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get deleteConfirmTitle => 'Delete this item?';

  @override
  String get cacheWriteError => 'Changes could not be saved on this device';

  @override
  String get unknownError => 'Something went wrong';

  @override
  String get startupError =>
      'The app couldn\'t start. Please close it and open it again.';
}
