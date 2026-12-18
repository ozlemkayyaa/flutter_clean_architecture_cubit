import 'package:app_architecture/app/common/gen/app_localizations.dart';
import 'package:flutter/widgets.dart';

/// The copy a test device (en-US) sees. Expectations read it instead of a
/// literal, so changing a translation never breaks a test.
final AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));
